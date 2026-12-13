// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/tile_icon.dart';
import '../../feedback/data/email_submission_service.dart';
import '../cubit/closed_testing_cubit.dart';

/// Opens the Google Play Closed Testing invitation dialogue.
///
/// When [fromAutoPrompt] is true, any dismissal (`Maybe Later` or back navigation)
/// permanently marks the one-time startup prompt as handled.
Future<void> showClosedTestingDialog(
  BuildContext context, {
  bool fromAutoPrompt = false,
}) async {
  final cubit = context.read<ClosedTestingCubit>();
  cubit.clearDialogTransientState();

  await showDialog<void>(
    context: context,
    barrierDismissible: !fromAutoPrompt,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _ClosedTestingDialog(fromAutoPrompt: fromAutoPrompt),
    ),
  );

  if (fromAutoPrompt && !cubit.state.promptHandled) {
    await cubit.dismissAutoPrompt();
  }
}

class _ClosedTestingDialog extends StatefulWidget {
  const _ClosedTestingDialog({required this.fromAutoPrompt});

  final bool fromAutoPrompt;

  @override
  State<_ClosedTestingDialog> createState() => _ClosedTestingDialogState();
}

class _ClosedTestingDialogState extends State<_ClosedTestingDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  String _currentInput = '';

  @override
  void initState() {
    super.initState();
    final existing = context.read<ClosedTestingCubit>().state.submittedEmail ?? '';
    _emailController = TextEditingController(text: existing);
    _currentInput = existing;
    _emailController.addListener(_onEmailChanged);
  }

  void _onEmailChanged() {
    if (!mounted) return;
    final cubit = context.read<ClosedTestingCubit>();
    if (cubit.state.errorMessage != null) {
      cubit.clearDialogTransientState();
    }
    final next = _emailController.text;
    if (next != _currentInput) {
      setState(() => _currentInput = next);
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_onEmailChanged);
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit({bool allowResubmitSameEmail = false}) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    await context.read<ClosedTestingCubit>().submitEmail(
          _emailController.text.trim(),
          allowResubmitSameEmail: allowResubmitSameEmail,
        );
  }

  Future<void> _dismiss() async {
    HapticFeedback.selectionClick();
    final cubit = context.read<ClosedTestingCubit>();
    if (widget.fromAutoPrompt) {
      await cubit.dismissAutoPrompt();
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _openPlayStore() async {
    HapticFeedback.selectionClick();
    final opened = await context.read<ClosedTestingCubit>().openPlayStore();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Play Store')),
      );
    }
  }

  Future<void> _openMailFallback() async {
    HapticFeedback.selectionClick();
    final email = _emailController.text.trim();
    final opened = await context.read<ClosedTestingCubit>().openMailFallback(email);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No email app available on this device')),
      );
    }
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '${months[local.month - 1]} ${local.day}, ${local.year} · $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = context.watch<ClosedTestingCubit>().state;

    final normalizedInput = _currentInput.trim().toLowerCase();
    final normalizedSaved = state.submittedEmail?.trim().toLowerCase() ?? '';
    final isSameSubmittedEmail =
        state.hasSubmitted && normalizedInput.isNotEmpty && normalizedInput == normalizedSaved;

    return PopScope(
      canPop: !state.isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && widget.fromAutoPrompt && !state.promptHandled) {
          context.read<ClosedTestingCubit>().dismissAutoPrompt();
        }
      },
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        backgroundColor: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const TileIcon(Symbols.shop_rounded, active: true, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const StatusPill('Google Play · Closed Beta', highlighted: true),
                          const SizedBox(height: 6),
                          Text(
                            'Help Us Improve Switchly!',
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                    if (!state.isSubmitting && !state.justSucceeded)
                      IconButton(
                        tooltip: 'Close',
                        onPressed: _dismiss,
                        icon: const Icon(Symbols.close_rounded, size: 20),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Switchly is now available on Google Play through our Closed Testing program!',
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'Join the testing program to receive updates directly through Google Play, making it easier to install new versions and keep Switchly up to date.\n\nWe would love to have you as one of our testers!',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                const _DataLossWarningCard(),
                const SizedBox(height: 14),
                if (state.justSucceeded) ...[
                  _StatusNoticeCard(
                    color: scheme.tertiary,
                    icon: Symbols.check_circle_rounded,
                    title: 'Access Request Submitted',
                    message:
                        'Submitted ${state.submittedEmail}. You will receive an email once your account is added to Google Play Closed Testing.',
                    actionLabel: 'Open Google Play Store',
                    onAction: _openPlayStore,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ] else ...[
                  if (state.hasSubmitted) ...[
                    _StatusNoticeCard(
                      color: scheme.tertiary,
                      icon: Symbols.verified_rounded,
                      title: 'Request on file',
                      message: state.submittedAt != null
                          ? 'Requested for ${state.submittedEmail}\n${_formatDate(state.submittedAt!)}'
                          : 'Requested for ${state.submittedEmail}',
                      actionLabel: 'Open Google Play Store',
                      onAction: _openPlayStore,
                    ),
                    const SizedBox(height: 14),
                  ],
                  Form(
                    key: _formKey,
                    child: TextFormField(
                      controller: _emailController,
                      enabled: !state.isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!isSameSubmittedEmail) {
                          _submit();
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Google Account Email',
                        hintText: 'you@gmail.com',
                        prefixIcon: const Icon(Symbols.mail_rounded),
                        helperText: state.hasSubmitted
                            ? 'Enter a different Google account email to update your request.'
                            : 'Use the email signed into Google Play on this device.',
                        helperMaxLines: 2,
                      ),
                      validator: EmailSubmissionService.validateEmail,
                    ),
                  ),
                  if (state.errorMessage != null) ...[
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
                                  state.errorMessage!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _openMailFallback,
                              icon: const Icon(Symbols.open_in_new_rounded, size: 16),
                              label: const Text('Send with Email App'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: state.isSubmitting
                        ? null
                        : () => _submit(allowResubmitSameEmail: isSameSubmittedEmail),
                    child: state.isSubmitting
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
                              const Text('Submitting...'),
                            ],
                          )
                        : Text(
                            isSameSubmittedEmail
                                ? 'Resend Request'
                                : 'Join Closed Testing',
                          ),
                  ),
                  if (!state.hasSubmitted) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: state.isSubmitting ? null : _openPlayStore,
                      icon: const Icon(Symbols.open_in_new_rounded, size: 16),
                      label: const Text('Open Google Play Store'),
                    ),
                  ],
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: state.isSubmitting ? null : _dismiss,
                    child: Text(widget.fromAutoPrompt ? 'Maybe Later' : 'Close'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DataLossWarningCard extends StatelessWidget {
  const _DataLossWarningCard();

  static const Color _amber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _amber.withValues(alpha: dark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _amber.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Symbols.warning_amber_rounded,
              size: 18,
              color: _amber,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'You may lose your app data (Payment QRs, Quick Texts, Reminders & settings) when switching to the Google Play version. Back up once from Settings → Backup & Restore first, then import your backup after installing from Google Play.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusNoticeCard extends StatelessWidget {
  const _StatusNoticeCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: theme.brightness == Brightness.dark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color, fill: 1),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(color: scheme.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const Icon(Symbols.open_in_new_rounded, size: 16),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
