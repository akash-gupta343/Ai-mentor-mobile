import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/firebase_auth_bridge.dart';

enum AuthStatus {
  unknown,
  authenticated,
  unauthenticated,
}

class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  const AuthState.unknown() : this(status: AuthStatus.unknown);

  final AuthStatus status;
  final UserModel? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  bool get needsProfileCompletion =>
      isAuthenticated && !(user?.isProfileComplete ?? false);

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider));
});

class AuthNotifier extends Notifier<AuthState> {
  static const String _profileCacheKey = 'user_profile';
  StreamSubscription<void>? _unauthSub;

  @override
  AuthState build() {
    _unauthSub?.cancel();
    _unauthSub =
        ref.watch(unauthorizedSignalProvider).stream.listen((_) async {
      await FirebaseAuthBridge.signOut();
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Your session expired. Please sign in again.',
      );
    });
    ref.onDispose(() => _unauthSub?.cancel());

    Future.microtask(hydrateSession);
    return const AuthState.unknown();
  }

  Future<void> hydrateSession() async {
    final storage = ref.read(tokenStorageProvider);
    final cache = ref.read(localCacheServiceProvider);
    final token = await storage.readToken();
    if (token == null || token.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    final cached = cache.readJson(_profileCacheKey);
    final cachedUser = cached != null && cached.data is Map<String, dynamic>
        ? UserModel.fromJson(cached.data as Map<String, dynamic>)
        : null;
    if (cachedUser != null) {
      state = AuthState(status: AuthStatus.authenticated, user: cachedUser);
    }

    try {
      final user = await ref.read(authRepositoryProvider).fetchProfile();
      await cache.saveJson(_profileCacheKey, user.toJson());
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await logout();
        return;
      }
      if (cachedUser == null) {
        state = AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: e.message,
        );
      }
    } catch (_) {
      if (cachedUser == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
      await _persistSession(result.token, 'email', result.user);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to sign in right now. Please try again.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String firstName,
    required String lastName,
    String? username,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await ref.read(authRepositoryProvider).register(
            firstName: firstName,
            lastName: lastName,
            username: username,
            email: email,
            password: password,
          );
      await _persistSession(result.token, 'email', result.user);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to create your account. Please try again.',
      );
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final idToken = await FirebaseAuthBridge.signInWithGoogleIdToken();
      if (idToken == null || idToken.isEmpty) {
        state = state.copyWith(isLoading: false);
        return false;
      }
      final result = await ref
          .read(authRepositoryProvider)
          .googleLogin(idToken: idToken);
      await _persistSession(result.token, 'google', result.user);
      return true;
    } on FirebaseAuthUnavailableException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Google Sign-In failed. Please try again.',
      );
      return false;
    }
  }

  Future<bool> completeProfile({
    required String bio,
    String? firstName,
    String? lastName,
    String? password,
    File? avatarFile,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await ref.read(authRepositoryProvider).completeProfile(
            bio: bio,
            firstName: firstName,
            lastName: lastName,
            password: password,
            avatarFile: avatarFile,
          );
      await ref
          .read(localCacheServiceProvider)
          .saveJson(_profileCacheKey, user.toJson());
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to save your profile. Please try again.',
      );
      return false;
    }
  }

  Future<void> refreshProfile() async {
    try {
      final user = await ref.read(authRepositoryProvider).fetchProfile();
      await ref
          .read(localCacheServiceProvider)
          .saveJson(_profileCacheKey, user.toJson());
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (_) {}
  }

  Future<void> updateCachedUser(UserModel user) async {
    await ref
        .read(localCacheServiceProvider)
        .saveJson(_profileCacheKey, user.toJson());
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  Future<void> logout() async {
    await ref.read(tokenStorageProvider).clearAll();
    await ref.read(localCacheServiceProvider).clearUserCaches();
    await FirebaseAuthBridge.signOut();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _persistSession(
    String token,
    String provider,
    UserModel user,
  ) async {
    final storage = ref.read(tokenStorageProvider);
    final cache = ref.read(localCacheServiceProvider);
    await storage.writeToken(token);
    await storage.writeAuthProvider(provider);
    await cache.saveJson(_profileCacheKey, user.toJson());
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
