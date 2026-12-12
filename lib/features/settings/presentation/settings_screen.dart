import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';
import '../../auth/models/user_model.dart';
import '../../auth/presentation/widgets/password_checklist.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/settings_models.dart';
import '../repositories/settings_repository.dart';
import 'legal_sheets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Future<void> _editProfileSheet() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;

    final updated = await showAppBottomSheet<bool>(
      context: context,
      builder: (_) => _EditProfileSheet(user: user),
    );
    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    }
  }

  Future<void> _contactSupportSheet() async {
    final userEmail = ref.read(authProvider).user?.email ?? '';
    final formKey = GlobalKey<FormState>();
    final subjectCtrl = TextEditingController();
    final messageCtrl = TextEditingController();

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xs,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetTitleHeader(
                  title: 'Contact Support',
                  subtitle:
                      'Send a message directly to the AI Mentor support team.',
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: subjectCtrl,
                  validator: (v) =>
                      ValidationRules.validateRequired(v, 'Subject'),
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'How can we help?',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: messageCtrl,
                  maxLines: 4,
                  validator: (v) =>
                      ValidationRules.validateRequired(v, 'Message'),
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          Navigator.pop(sheetCtx);
                          try {
                            final msg = await ref
                                .read(settingsRepositoryProvider)
                                .submitContactUs(
                                  email: userEmail,
                                  subject: subjectCtrl.text,
                                  message: messageCtrl.text,
                                );
                            if (!mounted) return;
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(msg)));
                          } on ApiException catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.message)),
                            );
                          }
                        },
                        child: const Text('Send Message'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    subjectCtrl.dispose();
    messageCtrl.dispose();
  }

  Future<void> _changePasswordSheet() async {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var passwordPreview = '';
    var obscureCurrent = true;
    var obscureNew = true;
    var obscureConfirm = true;

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xs,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetTitleHeader(
                    title: 'Change Password',
                    subtitle: 'Enter your current password and choose a new one',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    controller: currentCtrl,
                    obscureText: obscureCurrent,
                    validator: (v) =>
                        ValidationRules.validateRequired(v, 'Current password'),
                    decoration: InputDecoration(
                      labelText: 'Current password',
                      suffixIcon: IconButton(
                        onPressed: () => setSheetState(
                          () => obscureCurrent = !obscureCurrent,
                        ),
                        icon: Icon(
                          obscureCurrent
                              ? LucideIcons.eye
                              : LucideIcons.eyeOff,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: nextCtrl,
                    obscureText: obscureNew,
                    onChanged: (v) => setSheetState(() => passwordPreview = v),
                    validator: ValidationRules.validatePassword,
                    decoration: InputDecoration(
                      labelText: 'New password',
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setSheetState(() => obscureNew = !obscureNew),
                        icon: Icon(
                          obscureNew ? LucideIcons.eye : LucideIcons.eyeOff,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: obscureConfirm,
                    validator: (v) {
                      final required = ValidationRules.validateRequired(
                        v,
                        'Confirm new password',
                      );
                      if (required != null) return required;
                      if (v != nextCtrl.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Confirm new password',
                      suffixIcon: IconButton(
                        onPressed: () => setSheetState(
                          () => obscureConfirm = !obscureConfirm,
                        ),
                        icon: Icon(
                          obscureConfirm
                              ? LucideIcons.eye
                              : LucideIcons.eyeOff,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PasswordChecklist(password: passwordPreview),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(sheetCtx),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (!(formKey.currentState?.validate() ?? false)) {
                              return;
                            }
                            Navigator.pop(sheetCtx);
                            try {
                              final msg = await ref
                                  .read(settingsRepositoryProvider)
                                  .changePassword(
                                    currentPassword: currentCtrl.text,
                                    newPassword: nextCtrl.text,
                                  );
                              if (!mounted) return;
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(msg)));
                            } on ApiException catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                            }
                          },
                          child: const Text('Update Password'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    currentCtrl.dispose();
    nextCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _confirmDeleteAccountSheet() async {
    final confirmed = await showAppBottomSheet<bool>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xs,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Icon(
                  LucideIcons.triangleAlert,
                  color: context.appColors.error,
                  size: 28,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const SheetTitleHeader(title: 'Delete Account?'),
              const SizedBox(height: AppSpacing.md),
              Text(
                'This permanently deletes your profile, progress, and certificates. This action cannot be undone.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.appColors.textMuted,
                    ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetCtx, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.appColors.error,
                      ),
                      onPressed: () => Navigator.pop(sheetCtx, true),
                      child: const Text('Delete Permanently'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(settingsRepositoryProvider).deleteAccount();
      await ref.read(authProvider.notifier).logout();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final settingsAsync = ref.watch(userSettingsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: ScreenInsets.listPadding(context),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        AppAvatar(
                          name: user?.displayName ?? 'Learner',
                          imageUrl: user?.avatarUrl,
                          radius: 30,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.displayName ?? 'Learner',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? '',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if ((user?.bio ?? '').isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        user!.bio,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colors.textMuted,
                            ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: _editProfileSheet,
                      icon: const Icon(LucideIcons.userPen, size: 16),
                      label: const Text('Edit Profile & Photo'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _SectionLabel('Learning & Personalization'),
            Card(
              child: Column(
                children: [
                  _SettingsNavTile(
                    icon: LucideIcons.sparkles,
                    iconColor: colors.brandTeal,
                    title: 'Learning Preferences',
                    subtitle: 'Pace, teaching style & focus area',
                    onTap: () => context.push('/preferences'),
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.history,
                    iconColor: colors.actionBlue,
                    title: 'Watched Videos',
                    onTap: () => context.push('/watched-videos'),
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.award,
                    iconColor: colors.streak,
                    title: 'Certificates',
                    onTap: () => context.push('/certificates'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _SectionLabel('Appearance & Language'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Theme', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.sm),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(LucideIcons.sun, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(LucideIcons.moon, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(LucideIcons.laptop, size: 16),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (set) async {
                        final mode = set.first;
                        await ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(mode);
                        ref.read(settingsRepositoryProvider).updateSettings(
                              theme: mode.name,
                            );
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BottomSheetPickerField<String>(
                      label: 'App Language',
                      value: locale.languageCode,
                      prefixIcon: LucideIcons.languages,
                      options: LocaleNotifier.supportedLanguages.entries
                          .map(
                            (e) => SheetPickerOption(
                              value: e.key,
                              label: e.value,
                            ),
                          )
                          .toList(),
                      onChanged: (code) async {
                        await ref
                            .read(localeProvider.notifier)
                            .setLanguageCode(code);
                        ref.read(settingsRepositoryProvider).updateSettings(
                              language: code,
                            );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _SectionLabel('Notifications & Security'),
            settingsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const SizedBox.shrink(),
              data: (UserSettingsModel s) => Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Email notifications'),
                      value: s.emailNotifications,
                      onChanged: (val) async {
                        await ref
                            .read(settingsRepositoryProvider)
                            .updateSettings(emailNotifications: val);
                        ref.invalidate(userSettingsProvider);
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Push notifications'),
                      value: s.pushNotifications,
                      onChanged: (val) async {
                        await ref
                            .read(settingsRepositoryProvider)
                            .updateSettings(pushNotifications: val);
                        ref.invalidate(userSettingsProvider);
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Course updates'),
                      value: s.courseUpdates,
                      onChanged: (val) async {
                        await ref
                            .read(settingsRepositoryProvider)
                            .updateSettings(courseUpdates: val);
                        ref.invalidate(userSettingsProvider);
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Discussion replies'),
                      value: s.discussionReplies,
                      onChanged: (val) async {
                        await ref
                            .read(settingsRepositoryProvider)
                            .updateSettings(discussionReplies: val);
                        ref.invalidate(userSettingsProvider);
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Two-factor authentication'),
                      value: s.twoFactorAuth,
                      onChanged: (val) async {
                        await ref
                            .read(settingsRepositoryProvider)
                            .updateSettings(twoFactorAuth: val);
                        ref.invalidate(userSettingsProvider);
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Login alerts'),
                      value: s.loginAlerts,
                      onChanged: (val) async {
                        await ref
                            .read(settingsRepositoryProvider)
                            .updateSettings(loginAlerts: val);
                        ref.invalidate(userSettingsProvider);
                      },
                    ),
                    const Divider(),
                    _SettingsNavTile(
                      icon: LucideIcons.lock,
                      iconColor: colors.actionBlue,
                      title: 'Change Password',
                      onTap: _changePasswordSheet,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _SectionLabel('Support & Resources'),
            Card(
              child: Column(
                children: [
                  _SettingsNavTile(
                    icon: LucideIcons.lifeBuoy,
                    iconColor: colors.brandTeal,
                    title: 'Contact Support',
                    subtitle: 'Send a message to the support team',
                    onTap: _contactSupportSheet,
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.bookOpenCheck,
                    iconColor: colors.actionBlue,
                    title: 'Platform Documentation',
                    onTap: () => context.push('/docs'),
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.flag,
                    iconColor: colors.warning,
                    title: 'Report an Issue',
                    onTap: () => context.push('/report'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _SectionLabel('Legal & About'),
            Card(
              child: Column(
                children: [
                  _SettingsNavTile(
                    icon: LucideIcons.shieldCheck,
                    iconColor: colors.brandTeal,
                    title: 'Privacy Policy',
                    onTap: () => LegalSheets.showPrivacyPolicy(context),
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.fileText,
                    iconColor: colors.actionBlue,
                    title: 'Terms & Conditions',
                    onTap: () => LegalSheets.showTermsAndConditions(context),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.altSurface,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Icon(
                        LucideIcons.info,
                        size: 18,
                        color: colors.textMuted,
                      ),
                    ),
                    title: const Text('App Version'),
                    trailing: Text(
                      AppMeta.versionLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () => ref.read(authProvider.notifier).logout(),
              icon: const Icon(LucideIcons.logOut, size: 18),
              label: const Text('Sign Out'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _confirmDeleteAccountSheet,
              style: TextButton.styleFrom(foregroundColor: colors.error),
              child: const Text('Delete Account'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
      ),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  const _SettingsNavTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: Icon(
        LucideIcons.chevronRight,
        size: 18,
        color: colors.textMuted,
      ),
      onTap: onTap,
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.user});

  final UserModel user;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _firstController;
  late final TextEditingController _lastController;
  late final TextEditingController _emailController;
  late final TextEditingController _bioController;
  File? _pickedAvatar;
  String? _avatarError;
  String? _formError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _firstController = TextEditingController(text: widget.user.firstName);
    _lastController = TextEditingController(text: widget.user.lastName);
    _emailController = TextEditingController(text: widget.user.email);
    _bioController = TextEditingController(text: widget.user.bio);
  }

  @override
  void dispose() {
    _firstController.dispose();
    _lastController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 88,
    );
    if (picked == null || !mounted) return;
    final file = File(picked.path);
    final ext = picked.path.split('.').last.toLowerCase();
    if (!UploadLimits.allowedImageExtensions.contains(ext)) {
      setState(() => _avatarError = 'Use a JPEG, PNG, or WebP image.');
      return;
    }
    if (await file.length() > UploadLimits.maxAvatarBytes) {
      if (!mounted) return;
      setState(() => _avatarError = 'Profile photo must be 2 MB or smaller.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _pickedAvatar = file;
      _avatarError = null;
    });
  }

  Future<void> _chooseUploadSource() async {
    final source = await showAppBottomSheet<ImageSource>(
      context: context,
      builder: (pickerCtx) => SafeArea(
        top: false,
        child: Padding(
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
                onTap: () => Navigator.pop(pickerCtx, ImageSource.gallery),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(LucideIcons.camera),
                title: const Text('Camera'),
                onTap: () => Navigator.pop(pickerCtx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null) {
      await _pickImage(source);
    }
  }

  Future<void> _removePhoto() async {
    if (_pickedAvatar != null) {
      setState(() {
        _pickedAvatar = null;
        _avatarError = null;
      });
      return;
    }
    setState(() {
      _isSaving = true;
      _avatarError = null;
    });
    try {
      final updated =
          await ref.read(settingsRepositoryProvider).removeAvatar();
      await ref.read(authProvider.notifier).updateCachedUser(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => _avatarError = e.message);
    } catch (_) {
      if (mounted) setState(() => _avatarError = 'Unable to remove photo.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveChanges() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _formError = null;
    });
    try {
      final updated =
          await ref.read(settingsRepositoryProvider).updateProfile(
                firstName: _firstController.text,
                lastName: _lastController.text,
                email: _emailController.text,
                bio: _bioController.text,
                avatarFile: _pickedAvatar,
              );
      await ref.read(authProvider.notifier).updateCachedUser(updated);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _formError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _formError = 'Unable to update profile. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authProvider).user ?? widget.user;
    final colors = context.appColors;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.86;
    final hasExistingPhoto =
        currentUser.avatarUrl != null && currentUser.avatarUrl!.isNotEmpty;
    final canRemove = !_isSaving && (_pickedAvatar != null || hasExistingPhoto);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xs,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: SheetTitleHeader(
                title: 'Edit Profile',
                subtitle: 'Update your photo, contact email, and bio',
              ),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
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
                            _pickedAvatar != null
                                ? CircleAvatar(
                                    radius: 36,
                                    backgroundImage: FileImage(_pickedAvatar!),
                                  )
                                : AppAvatar(
                                    name: currentUser.displayName,
                                    imageUrl: currentUser.avatarUrl,
                                    radius: 36,
                                  ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: canRemove ? _removePhoto : null,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: colors.error,
                                    ),
                                    icon: const Icon(
                                      LucideIcons.trash2,
                                      size: 16,
                                    ),
                                    label: const Text('Remove'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed:
                                        _isSaving ? null : _chooseUploadSource,
                                    icon: const Icon(
                                      LucideIcons.upload,
                                      size: 16,
                                    ),
                                    label: const Text('Upload'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_avatarError != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _avatarError!,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colors.error),
                        ),
                      ],
                      if (_formError != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: colors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            border: Border.all(
                              color: colors.error.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            _formError!,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: colors.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _firstController,
                              enabled: !_isSaving,
                              textCapitalization: TextCapitalization.words,
                              validator: (v) =>
                                  ValidationRules.validateRequired(
                                v,
                                'First name',
                              ),
                              decoration: const InputDecoration(
                                labelText: 'First name',
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _lastController,
                              enabled: !_isSaving,
                              textCapitalization: TextCapitalization.words,
                              validator: (v) =>
                                  ValidationRules.validateRequired(
                                v,
                                'Last name',
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Last name',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _emailController,
                        enabled: !_isSaving,
                        keyboardType: TextInputType.emailAddress,
                        validator: ValidationRules.validateEmail,
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(LucideIcons.mail, size: 18),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _bioController,
                        enabled: !_isSaving,
                        maxLines: 3,
                        maxLength: ValidationRules.maxBioLength,
                        validator: ValidationRules.validateBio,
                        decoration: const InputDecoration(
                          labelText: 'Bio',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: colors.cardSurface,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveChanges,
                      child: _isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
