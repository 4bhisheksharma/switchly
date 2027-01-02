// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/ui/app_motion.dart';
import '../../../core/ui/inset_decoration.dart';
import '../../../core/ui/stamp_colors.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/tile_icon.dart';
import '../../feedback/data/email_submission_service.dart';
import '../../settings/data/backup_repository.dart';
import '../cubit/closed_testing_cubit.dart';

/// Tells people on the GitHub edition that it is being discontinued, and walks them through the
/// move to Google Play: back up, request a closed testing invite, install.
///
/// When [fromAutoPrompt] is true, any dismissal (`Remind me later` or back navigation) quiets
/// the startup notice for a few days.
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
  bool _backingUp = false;
  bool _backedUp = false;

  /// The result of the last backup: what was saved, or why it failed.
  String? _backupMessage;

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

  Future<void> _backUp() async {
    if (_backingUp) return;
    HapticFeedback.selectionClick();
    final channel = context.read<ClosedTestingCubit>().repository.channel;
    setState(() => _backingUp = true);
    try {
      final result = await BackupRepository(channel).exportBackup();
      if (!mounted || result.cancelled) return;
      setState(() {
        _backedUp = true;
        _backupMessage = 'Saved ${result.formatSummary()}. Keep the file somewhere safe.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _backedUp = false;
        _backupMessage = 'Backup failed. Try again, or use Settings → Backup & Restore.';
      });
    } finally {
      if (mounted) setState(() => _backingUp = false);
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

  List<Widget> _installStep({required bool enabled}) => [
        const _Step(
          number: 3,
          title: 'Flip to Play',
          message: 'Once you are in, install Switchly from Google Play. Until then the page may say it was not found.',
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: enabled ? _openPlayStore : null,
          icon: const Icon(Symbols.open_in_new_rounded, size: 16),
          label: const Text('Open Google Play'),
        ),
      ];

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
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: StatusPill('GitHub edition: signing off', highlighted: true),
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
                const SizedBox(height: 10),
                const _EditionSwitch(),
                const SizedBox(height: 16),
                Text('One last switch to flip', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'GitHub releases of Switchly are being discontinued. Its new home is Google Play, where updates install themselves.',
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'The Play version is still in closed testing, so you need an invite to get in.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 18),
                _Step(
                  number: 1,
                  done: _backedUp,
                  title: 'Pack your things',
                  message:
                      'Android may make you uninstall this version first, which erases its data. Save a backup now and import it on the Play version. Notification Vault history is not included.',
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _backingUp || state.isSubmitting ? null : _backUp,
                  icon: const Icon(Symbols.save_rounded, size: 16),
                  label: Text(_backedUp ? 'Back up again' : 'Back up now'),
                ),
                if (_backupMessage != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _backupMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _backedUp ? context.stamp.good : scheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _Step(
                  number: 2,
                  done: state.hasSubmitted,
                  title: 'Get your invite',
                  message: 'Send the Google account you use on the Play Store.',
                ),
                const SizedBox(height: 12),
                if (state.justSucceeded) ...[
                  _StatusNoticeCard(
                    color: scheme.tertiary,
                    icon: Symbols.check_circle_rounded,
                    title: 'Invite requested',
                    message:
                        'Requested for ${state.submittedEmail}. You will get an email once your account is added.',
                  ),
                  const SizedBox(height: 18),
                  ..._installStep(enabled: true),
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
                      title: 'Invite already requested',
                      message: state.submittedAt != null
                          ? 'Requested for ${state.submittedEmail}\n${_formatDate(state.submittedAt!)}'
                          : 'Requested for ${state.submittedEmail}',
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
                                ? 'Resend request'
                                : 'Request my invite',
                          ),
                  ),
                  const SizedBox(height: 18),
                  ..._installStep(enabled: !state.isSubmitting),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: state.isSubmitting ? null : _dismiss,
                    child: Text(widget.fromAutoPrompt ? 'Remind me later' : 'Close'),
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

/// Two keys in a dark slot, GitHub and Play. Shortly after it appears, the GitHub lamp goes out
/// and the Play key latches down instead.
class _EditionSwitch extends StatefulWidget {
  const _EditionSwitch();

  @override
  State<_EditionSwitch> createState() => _EditionSwitchState();
}

class _EditionSwitchState extends State<_EditionSwitch> with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReduced(context)) {
      _flip.value = 1;
    } else if (_flip.isDismissed) {
      _flip.forward();
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.stamp;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: InsetDecoration(
          radius: 10,
          color: c.tube,
          insets: const [BoxShadow(offset: Offset(0, 2), blurRadius: 3)],
        ),
        child: AnimatedBuilder(
          animation: _flip,
          builder: (context, _) {
            final onPlay = _flip.value >= 0.75;
            return Row(
              children: [
                _edition(Symbols.code_rounded, 'GitHub', active: !onPlay),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Lights up one arrow after another on the way to Play.
                      for (var i = 0; i < 3; i++)
                        Icon(
                          Symbols.chevron_right_rounded,
                          size: 20,
                          color: c.phosphor.withValues(
                            alpha: _flip.value >= 0.3 + i * 0.15 ? 1 : 0.2,
                          ),
                        ),
                    ],
                  ),
                ),
                _edition(Symbols.shop_rounded, 'Play', active: onPlay),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _edition(IconData icon, String label, {required bool active}) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TileIcon(icon, active: active, size: 48),
          const SizedBox(height: 6),
          StatusPill(label, highlighted: active),
        ],
      );
}

/// A numbered step of the move, ticked off when [done].
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.message,
    this.done = false,
  });

  final int number;
  final String title;
  final String message;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: done ? 'Done' : null,
          child: StatusPill(done ? '✓' : '$number', highlighted: done),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusNoticeCard extends StatelessWidget {
  const _StatusNoticeCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.message,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String message;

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
        ],
      ),
    );
  }
}
