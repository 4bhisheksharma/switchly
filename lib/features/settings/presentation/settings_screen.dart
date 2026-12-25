// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/config/app_config.dart';
import '../../../core/platform/qs_channel.dart';
import '../../../core/sound/sfx.dart';
import '../../../core/ui/key_click_splash.dart';
import '../../../core/ui/stamp_colors.dart';
import '../../../core/widgets/latch_keys.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/tile_icon.dart';
import '../../calendar/data/bs_format.dart';
import '../../closed_testing/cubit/closed_testing_cubit.dart';
import '../../data_pack/bloc/data_pack_cubit.dart';
import '../../closed_testing/presentation/closed_testing_dialog.dart';
import '../../display/bloc/display_bloc.dart';
import '../../dns/bloc/dns_bloc.dart';
import '../../feedback/presentation/suggestion_sheet.dart';
import '../../payment_qr/bloc/payment_qr_bloc.dart';
import '../../power/bloc/power_cubits.dart';
import '../../profiles/bloc/profiles_bloc.dart';
import '../../public_mode/bloc/public_mode_bloc.dart';
import '../../quick_texts/bloc/quick_texts_bloc.dart';
import '../../reminders/bloc/reminders_bloc.dart';
import '../../screen_time/bloc/screen_time_bloc.dart';
import '../../setup/bloc/setup_bloc.dart';
import '../../setup/presentation/add_tiles.dart';
import '../../setup/presentation/permission_sheet.dart';
import '../../updater/presentation/update_tile.dart';
import '../data/backup_repository.dart';
import '../sound_settings.dart';
import '../theme_cubit.dart';
import '../tile_message_cubit.dart';
import '../../../core/widgets/rocker_switch.dart';

/// App preferences: appearance, Quick Settings setup, updates, and privacy info.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = AppConfig.versionName;
  bool _exportingBackup = false;
  bool _importingBackup = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await context.read<QsChannel>().getAppVersion();
      if (mounted && info.versionName.isNotEmpty) {
        setState(() => _version = info.versionName);
      }
    } catch (_) {
      // Keep AppConfig.versionName fallback in tests or offline checks.
    }
  }

  Future<void> _launchUrl(String url) async {
    HapticFeedback.selectionClick();
    final channel = context.read<QsChannel>();
    final success = await channel.openUrl(url);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open $url'),
          action: SnackBarAction(
            label: 'Copy',
            onPressed: () => Clipboard.setData(ClipboardData(text: url)),
          ),
        ),
      );
    }
  }

  BackupRepository _resolveBackupRepository() {
    try {
      return context.read<BackupRepository>();
    } catch (_) {
      return BackupRepository(context.read<QsChannel>());
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)));
  }

  String _readableBackupError(Object error) {
    if (error is PlatformException) {
      return error.message?.trim().isNotEmpty == true
          ? error.message!.trim()
          : 'Backup operation failed.';
    }
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    return raw.isEmpty ? 'Backup operation failed.' : raw;
  }

  Future<void> _exportBackup() async {
    if (_exportingBackup || _importingBackup) return;
    HapticFeedback.selectionClick();
    setState(() => _exportingBackup = true);

    try {
      final result = await _resolveBackupRepository().exportBackup();
      if (!mounted || result.cancelled) return;
      _showSnack('Backup exported (${result.formatSummary()})');
    } catch (e) {
      _showSnack(_readableBackupError(e));
    } finally {
      if (mounted) setState(() => _exportingBackup = false);
    }
  }

  Future<void> _importBackup() async {
    if (_exportingBackup || _importingBackup) return;
    HapticFeedback.selectionClick();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore from backup?'),
        content: const Text(
          'Selected .switchly backup will replace your saved payment QRs, quick texts, reminders, profiles, and settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Choose Backup'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _importingBackup = true);
    try {
      final result = await _resolveBackupRepository().importBackup();
      if (!mounted || result.cancelled) return;
      await _reloadAllStateAfterRestore();
      _showSnack('Restored ${result.formatSummary()}');
    } catch (e) {
      _showSnack(_readableBackupError(e));
    } finally {
      if (mounted) setState(() => _importingBackup = false);
    }
  }

  Future<void> _reloadAllStateAfterRestore() async {
    _trySync(() => context.read<QuickTextsBloc>().add(const QuickTextsStarted()));
    _trySync(() => context.read<PaymentQrBloc>().add(const PaymentQrsStarted()));
    _trySync(() => context.read<RemindersBloc>().add(const RemindersStarted()));
    _trySync(() => context.read<ProfilesBloc>().add(const ProfilesStarted()));
    _trySync(() => context.read<DnsBloc>().add(const DnsStarted()));
    _trySync(() => context.read<DisplayBloc>().add(const DisplayStarted()));
    _trySync(() => context.read<ScreenTimeBloc>().add(const ScreenTimeStarted()));
    _trySync(() => context.read<PublicModeBloc>().add(const PublicModeStarted()));
    _trySync(() => context.read<SetupBloc>().add(const SetupPermissionCheckRequested()));
    _trySync(() => context.read<CaffeineCubit>().load());
    _trySync(() => context.read<DataPackCubit>().load());

    await Future.wait([
      _tryRun(() => context.read<ThemeCubit>().reload()),
      _tryRun(() => context.read<TileMessageCubit>().reload()),
      _tryRun(() => context.read<BsScriptCubit>().reload()),
      _tryRun(SoundSettings.load),
    ]);
  }

  Future<void> _tryRun(Future<void> Function() action) async {
    if (!mounted) return;
    try {
      await action();
    } catch (_) {
      // Optional in isolated widget tests.
    }
  }

  void _trySync(VoidCallback action) {
    if (!mounted) return;
    try {
      action();
    } catch (_) {
      // Optional in isolated widget tests.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final themeMode = context.watch<ThemeCubit>().state;
    final showTileMsg = context.watch<TileMessageCubit>().state;
    final setup = context.watch<SetupBloc>().state;
    final hasSecurePermission = setup.hasPermission;
    ClosedTestingState? closedTestingState;
    try {
      closedTestingState = context.watch<ClosedTestingCubit>().state;
    } catch (_) {
      closedTestingState = null;
    }

    final themeSubtitle = switch (themeMode) {
      ThemeMode.system => 'Matches device appearance',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverAppBar(pinned: true, toolbarHeight: 60, title: Text('Settings')),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            sliver: SliverList.list(
              children: [
                const SectionHeader('Appearance'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const TileIcon(Symbols.contrast_rounded, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Theme', style: theme.textTheme.titleMedium),
                                  const SizedBox(height: 2),
                                  Text(
                                    themeSubtitle,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _ThemePreviewOption(
                                mode: ThemeMode.system,
                                label: 'System',
                                selected: themeMode == ThemeMode.system,
                                onTap: () => _selectTheme(context, ThemeMode.system),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _ThemePreviewOption(
                                mode: ThemeMode.light,
                                label: 'Light',
                                selected: themeMode == ThemeMode.light,
                                onTap: () => _selectTheme(context, ThemeMode.light),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _ThemePreviewOption(
                                mode: ThemeMode.dark,
                                label: 'Dark',
                                selected: themeMode == ThemeMode.dark,
                                onTap: () => _selectTheme(context, ThemeMode.dark),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 28),
                        ValueListenableBuilder<bool>(
                          valueListenable: Sfx.enabledListenable,
                          builder: (context, on, _) => RockerListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: TileIcon(Symbols.graphic_eq_rounded, size: 40, active: on),
                            title: const Text('Sound effects'),
                            subtitle: const Text(
                              'Key clicks, switches and slider notches. Quiet while the phone is on silent or vibrate.',
                            ),
                            value: on,
                            onChanged: (value) async {
                              await SoundSettings.set(value);
                              // The switch that turned sound back on is the first thing heard.
                              if (value) Sfx.rocker();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SectionHeader('Quick Settings'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: TileIcon(
                          Symbols.key_rounded,
                          active: hasSecurePermission,
                          size: 40,
                        ),
                        title: const Text('System settings access'),
                        subtitle: Text(
                          hasSecurePermission
                              ? 'Granted for DNS, display & debugging tiles'
                              : 'Required for Private DNS, Grayscale & Animation',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusPill(
                              hasSecurePermission ? 'Granted' : 'Set up',
                              highlighted: hasSecurePermission,
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Symbols.chevron_right_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                          ],
                        ),
                        onTap: () => showPermissionSheet(context),
                      ),
                      const Divider(height: 1, indent: 68),
                      ListTile(
                        leading: const TileIcon(Symbols.dashboard_rounded, size: 40),
                        title: const Text('How to add tiles'),
                        subtitle: const Text('Guide for pinning Switchly tiles to Quick Settings'),
                        trailing: Icon(
                          Symbols.chevron_right_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                        onTap: () => showAddTilesHelp(context),
                      ),
                      const Divider(height: 1, indent: 68),
                      RockerListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        secondary: const TileIcon(Symbols.notifications_rounded, size: 40),
                        title: Text(
                          'Confirmation banner',
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        subtitle: Text(
                          'Show brief status feedback after tapping a Quick Settings tile.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        value: showTileMsg,
                        onChanged: (v) {
                          HapticFeedback.selectionClick();
                          context.read<TileMessageCubit>().set(v);
                        },
                      ),
                    ],
                  ),
                ),
                const SectionHeader('Backup & Restore'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        enabled: !_exportingBackup && !_importingBackup,
                        leading: const TileIcon(Symbols.upload_file_rounded, size: 40),
                        title: const Text('Export backup'),
                        subtitle: const Text('Save payment QRs, quick texts, reminders & settings'),
                        trailing: _exportingBackup
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: scheme.primary,
                                ),
                              )
                            : Icon(
                                Symbols.chevron_right_rounded,
                                size: 20,
                                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                              ),
                        onTap: _exportBackup,
                      ),
                      const Divider(height: 1, indent: 68),
                      ListTile(
                        enabled: !_exportingBackup && !_importingBackup,
                        leading: const TileIcon(Symbols.restore_page_rounded, size: 40),
                        title: const Text('Import backup'),
                        subtitle: const Text('Restore saved data from a .switchly backup file'),
                        trailing: _importingBackup
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: scheme.primary,
                                ),
                              )
                            : Icon(
                                Symbols.chevron_right_rounded,
                                size: 20,
                                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                              ),
                        onTap: _importBackup,
                      ),
                    ],
                  ),
                ),
                const SectionHeader('Updates'),
                Card(
                  child: Column(
                    children: [
                      const UpdateCheckTile(),
                      if (closedTestingState != null && closedTestingState.eligible) ...[
                        const Divider(height: 1, indent: 68),
                        ListTile(
                          leading: TileIcon(
                            Symbols.shop_rounded,
                            active: closedTestingState.hasSubmitted,
                            size: 40,
                          ),
                          title: const Text('Join Play Store Closed Testing'),
                          subtitle: Text(
                            closedTestingState.hasSubmitted
                                ? 'Requested for ${closedTestingState.submittedEmail} · Open Play Store'
                                : 'Download Switchly from Google Play Store instead',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusPill(
                                closedTestingState.hasSubmitted ? 'Requested' : 'Beta',
                                highlighted: closedTestingState.hasSubmitted,
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Symbols.chevron_right_rounded,
                                size: 20,
                                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                              ),
                            ],
                          ),
                          onTap: () => showClosedTestingDialog(context),
                        ),
                      ],
                    ],
                  ),
                ),
                const SectionHeader('Feedback'),
                Card(
                  child: ListTile(
                    leading: const TileIcon(Symbols.lightbulb_rounded, active: true, size: 40),
                    title: const Text('Suggestion box'),
                    subtitle: const Text('Mail a new feature idea directly to the developer'),
                    trailing: Icon(
                      Symbols.chevron_right_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                    onTap: () => showSuggestionSheet(context),
                  ),
                ),
                const SectionHeader('About'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const TileIcon(Symbols.shield_rounded, active: true, size: 40),
                        title: Text('Switchly v$_version'),
                        subtitle: const Text('100% offline · Zero data collection'),
                      ),
                      const Divider(height: 1, indent: 68),
                      _AboutLinkTile(
                        icon: Symbols.policy_rounded,
                        title: 'Privacy Policy',
                        onTap: () => _launchUrl(AppConfig.privacyPolicyUrl),
                      ),
                      const Divider(height: 1, indent: 68),
                      _AboutLinkTile(
                        icon: Symbols.balance_rounded,
                        title: 'GPL-3.0 License',
                        onTap: () => _launchUrl(AppConfig.licenseUrl),
                      ),
                      const Divider(height: 1, indent: 68),
                      _AboutLinkTile(
                        icon: Symbols.code_rounded,
                        title: 'Source Code',
                        onTap: () => _launchUrl(AppConfig.githubRepoUrl),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _selectTheme(BuildContext context, ThemeMode mode) {
    HapticFeedback.selectionClick();
    context.read<ThemeCubit>().setThemeMode(mode);
  }
}

class _ThemePreviewOption extends StatelessWidget {
  const _ThemePreviewOption({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final c = StampColors.of(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? c.tomato : c.line, width: selected ? 1.5 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: QuietInk(
        child: InkWell(
          onTap: selected
              ? null
              : () {
                  Sfx.latch();
                  onTap();
                },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Column(
              children: [
                SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: switch (mode) {
                      ThemeMode.light => const _MiniUiMock(dark: false),
                      ThemeMode.dark => const _MiniUiMock(dark: true),
                      ThemeMode.system => const Row(
                        children: [
                          Expanded(child: _MiniUiMock(dark: false, half: true)),
                          Expanded(child: _MiniUiMock(dark: true, half: true)),
                        ],
                      ),
                    },
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected ? c.ink : c.muted,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                LatchLamp(isLit: selected, width: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniUiMock extends StatelessWidget {
  const _MiniUiMock({required this.dark, this.half = false});

  final bool dark;
  final bool half;

  @override
  Widget build(BuildContext context) {
    final palette = dark ? StampColors.dark : StampColors.light;
    final bg = palette.page;
    final card = palette.surface;
    final line = palette.lineStrong;
    final accent = palette.tomato;

    return Container(
      color: bg,
      padding: EdgeInsets.symmetric(horizontal: half ? 4 : 7, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 7,
            width: half ? 18 : 30,
            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(3)),
          ),
          Container(
            height: 24,
            width: double.infinity,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: line, width: 0.7),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 4,
                  width: half ? 14 : 28,
                  decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 3),
                Container(
                  height: 3,
                  width: half ? 10 : 18,
                  decoration: BoxDecoration(
                    color: line.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutLinkTile extends StatelessWidget {
  const _AboutLinkTile({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: TileIcon(icon, size: 40),
      title: Text(title),
      trailing: Icon(
        Symbols.open_in_new_rounded,
        size: 18,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
      ),
      onTap: onTap,
    );
  }
}
