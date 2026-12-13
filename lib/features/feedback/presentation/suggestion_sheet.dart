// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/platform/qs_channel.dart';
import '../../../core/widgets/tile_icon.dart';
import '../../closed_testing/cubit/closed_testing_cubit.dart';
import '../data/email_submission_service.dart';
import '../data/suggestion_repository.dart';

/// Opens the Feature Suggestion modal bottom sheet from Settings.
Future<void> showSuggestionSheet(
  BuildContext context, {
  SuggestionRepository? repository,
}) {
  HapticFeedback.lightImpact();
  final channel = context.read<QsChannel>();
  EmailSubmissionService? emailService;
  try {
    emailService = context.read<EmailSubmissionService>();
  } catch (_) {
    // Optional in isolated widget tests; SuggestionRepository falls back cleanly.
  }

  String prefilledEmail = '';
  try {
    prefilledEmail = context.read<ClosedTestingCubit>().state.submittedEmail ?? '';
  } catch (_) {
    // Optional if ClosedTestingCubit is absent in isolated widget tests.
  }

  final effectiveRepo = repository ??
      SuggestionRepository(channel: channel, emailService: emailService);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SuggestionSheet(
      repository: effectiveRepo,
      initialEmail: prefilledEmail,
    ),
  );
}

class _SuggestionSheet extends StatefulWidget {
  const _SuggestionSheet({
    required this.repository,
    this.initialEmail = '',
  });

  final SuggestionRepository repository;
  final String initialEmail;

  @override
  State<_SuggestionSheet> createState() => _SuggestionSheetState();
}

class _SuggestionSheetState extends State<_SuggestionSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController = TextEditingController();
  late final TextEditingController _detailsController = TextEditingController();
  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail);

  bool _submitting = false;
  bool _submitted = false;
  String? _errorMessage;

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await widget.repository.submitSuggestion(
        title: _titleController.text,
        details: _detailsController.text,
        replyEmail: _emailController.text,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitted = true;
      });
    } on EmailSubmissionException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = 'Could not send your suggestion right now.';
      });
    }
  }

  Future<void> _openMailClient() async {
    HapticFeedback.selectionClick();
    final opened = await widget.repository.openMailFallback(
      title: _titleController.text,
      details: _detailsController.text,
      replyEmail: _emailController.text,
    );
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No email app available on this device')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          4,
          22,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const TileIcon(Symbols.lightbulb_rounded, active: true, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Suggest a Feature', style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 2),
                      Text(
                        'Tell us what tool or Quick Settings tile you want next.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_submitted) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.tertiary.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.12 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: scheme.tertiary.withValues(alpha: 0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Symbols.check_circle_rounded, color: scheme.tertiary, fill: 1),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Suggestion sent!', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            'Your feature idea was emailed to the developer. Thank you for helping shape Switchly.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ] else ...[
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      enabled: !_submitting,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Feature title (optional)',
                        hintText: 'e.g. One-tap Hotspot timer tile',
                        prefixIcon: Icon(Symbols.edit_note_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _detailsController,
                      enabled: !_submitting,
                      minLines: 3,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        labelText: 'What should Switchly build?',
                        hintText: 'Describe the feature and how you would use it...',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) {
                        final text = v?.trim() ?? '';
                        if (text.length < 5) {
                          return 'Please enter at least 5 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      enabled: !_submitting,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Your email (optional)',
                        hintText: 'If you would like a follow-up reply',
                        prefixIcon: Icon(Symbols.mail_rounded),
                      ),
                      validator: (v) =>
                          EmailSubmissionService.validateEmail(v, required: false),
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.error.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Symbols.error_outline_rounded,
                            size: 18,
                            color: scheme.onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openMailClient,
                          icon: const Icon(Symbols.mail_rounded, size: 18),
                          label: const Text('Send via Email App instead'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text('Sending suggestion...'),
                        ],
                      )
                    : const Text('Send Suggestion'),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: _submitting ? null : _openMailClient,
                icon: const Icon(Symbols.open_in_new_rounded, size: 16),
                label: const Text('Compose in Email App'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
