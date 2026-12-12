import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/system_bars.dart';
import '../../auth/providers/auth_provider.dart';
import '../repositories/settings_repository.dart';

class ReportIssueScreen extends ConsumerStatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  ConsumerState<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends ConsumerState<ReportIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _courseController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  String _reportType = 'Course Content';
  String _subType = 'Video / Audio Playback';
  bool _isSubmitting = false;

  static const _reportTypes = [
    'Course Content',
    'AI Video Generation',
    'Certificate',
    'Payment / Access',
    'Technical Bug',
  ];

  static const _subTypes = [
    'Video / Audio Playback',
    'Incorrect Information',
    'Missing Lesson / Notes',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _emailController.text = ref.read(authProvider).user?.email ?? '';
  }

  @override
  void dispose() {
    _courseController.dispose();
    _descriptionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      await ref.read(settingsRepositoryProvider).submitCourseReport(
            reportType: _reportType,
            subType: _subType,
            description: _descriptionController.text,
            courseName: _courseController.text,
            email: _emailController.text,
            phone: _phoneController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Issue report submitted. Thank you!')),
      );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report an Issue')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              BottomSheetPickerField<String>(
                label: 'Issue Category',
                value: _reportType,
                options: _reportTypes
                    .map((t) => SheetPickerOption(value: t, label: t))
                    .toList(),
                onChanged: (v) => setState(() => _reportType = v),
              ),
              const SizedBox(height: AppSpacing.md),
              BottomSheetPickerField<String>(
                label: 'Issue Sub-Type',
                value: _subType,
                options: _subTypes
                    .map((t) => SheetPickerOption(value: t, label: t))
                    .toList(),
                onChanged: (v) => setState(() => _subType = v),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _courseController,
                decoration: const InputDecoration(
                  labelText: 'Course Name (optional)',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                maxLength: ValidationRules.maxReportDescriptionLength,
                validator: ValidationRules.validateReportDescription,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Describe the issue in at least 20 characters...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: ValidationRules.validateEmail,
                decoration: const InputDecoration(labelText: 'Contact Email'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                validator: ValidationRules.validatePhoneOptional,
                decoration: const InputDecoration(
                  labelText: 'Phone Number (optional)',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: Text(_isSubmitting ? 'Submitting...' : 'Submit Report'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
