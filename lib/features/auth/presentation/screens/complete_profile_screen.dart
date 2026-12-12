import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';
import '../../../settings/presentation/legal_sheets.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/password_checklist.dart';

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _imagePicker = ImagePicker();

  File? _avatarFile;
  String? _fileError;
  String _passwordValue = '';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    if (user != null) {
      _firstNameController.text = user.firstName;
      _lastNameController.text = user.lastName;
      _bioController.text = user.bio;
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _bioController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 88,
    );
    if (picked == null) return;

    final file = File(picked.path);
    final ext = picked.path.split('.').last.toLowerCase();
    final size = await file.length();

    if (!UploadLimits.allowedImageExtensions.contains(ext)) {
      if (!mounted) return;
      setState(() {
        _fileError = 'Please choose a JPEG, PNG, or WebP image.';
      });
      return;
    }

    if (size > UploadLimits.maxAvatarBytes) {
      if (!mounted) return;
      setState(() {
        _fileError = 'Profile photo must be 2 MB or smaller.';
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _avatarFile = file;
      _fileError = null;
    });
  }

  void _showPhotoPicker() {
    showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetTitleHeader(
              title: 'Upload Photo',
              subtitle: 'Select a photo from Photos or take a new one',
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Photos'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickAvatar(ImageSource.gallery);
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickAvatar(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    ref.read(authProvider.notifier).clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = ref.read(authProvider).user;
    final needsPassword = user != null && user.isGoogleUser && !user.hasPassword;

    await ref.read(authProvider.notifier).completeProfile(
          bio: _bioController.text,
          firstName: _firstNameController.text,
          lastName: _lastNameController.text,
          password: needsPassword ? _passwordController.text : null,
          avatarFile: _avatarFile,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final colors = context.appColors;
    final needsPassword = user != null && user.isGoogleUser && !user.hasPassword;

    return AuthScaffold(
      useUptoLogo: true,
      eyebrow: 'One Last Step',
      title: 'Complete your profile',
      subtitle:
          'Personalize your profile before entering your learning workspace.',
      errorMessage: _fileError ?? authState.errorMessage,
      footer: const LegalLinksRow(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colors.altSurface,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: [
                  _avatarFile != null
                      ? CircleAvatar(
                          radius: 38,
                          backgroundImage: FileImage(_avatarFile!),
                        )
                      : AppAvatar(
                          name: user?.displayName ?? 'AI Mentor',
                          imageUrl: user?.avatarUrl,
                          radius: 38,
                        ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'JPEG, PNG, or WebP · max 2 MB',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: (!authState.isLoading && _avatarFile != null)
                              ? () => setState(() {
                                    _avatarFile = null;
                                    _fileError = null;
                                  })
                              : null,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.error,
                          ),
                          icon: const Icon(LucideIcons.trash2, size: 16),
                          label: const Text('Remove'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: authState.isLoading ? null : _showPhotoPicker,
                          icon: const Icon(LucideIcons.upload, size: 16),
                          label: const Text('Upload'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _firstNameController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) =>
                        ValidationRules.validateRequired(v, 'First name'),
                    decoration: const InputDecoration(
                      labelText: 'First name',
                      prefixIcon: Icon(LucideIcons.user, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _lastNameController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) =>
                        ValidationRules.validateRequired(v, 'Last name'),
                    decoration: const InputDecoration(labelText: 'Last name'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _bioController,
              maxLines: 3,
              maxLength: ValidationRules.maxBioLength,
              validator: ValidationRules.validateBio,
              decoration: const InputDecoration(
                labelText: 'Learning bio',
                hintText:
                    'Share your goals, background, or skills you want to build.',
                alignLabelWithHint: true,
              ),
            ),
            if (needsPassword) ...[
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                onChanged: (v) => setState(() => _passwordValue = v),
                validator: ValidationRules.validatePassword,
                decoration: InputDecoration(
                  labelText: 'Create account password',
                  prefixIcon: const Icon(LucideIcons.lock, size: 18),
                  suffixIcon: IconButton(
                    tooltip:
                        _obscurePassword ? 'Show password' : 'Hide password',
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                    icon: Icon(
                      _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordChecklist(password: _passwordValue),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Confirm your password';
                  if (v != _passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Confirm password',
                  prefixIcon: const Icon(LucideIcons.shieldCheck, size: 18),
                  suffixIcon: IconButton(
                    tooltip: _obscureConfirmPassword
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: () {
                      setState(
                        () => _obscureConfirmPassword = !_obscureConfirmPassword,
                      );
                    },
                    icon: Icon(
                      _obscureConfirmPassword
                          ? LucideIcons.eye
                          : LucideIcons.eyeOff,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: authState.isLoading ? null : _submit,
              child: authState.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save & Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
