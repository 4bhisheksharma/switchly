import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/tiles/tile_catalog.dart';
import '../../../core/widgets/hero_status_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/select_chip.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/tile_icon.dart';
import '../../setup/presentation/add_tiles.dart';
import '../bloc/notification_vault_bloc.dart';
import '../data/notification_vault_models.dart';
import '../../../core/widgets/rocker_switch.dart';

/// Searchable offline history of dismissed notifications for recovering alerts and OTPs.
class NotificationVaultScreen extends StatefulWidget {
  const NotificationVaultScreen({super.key});

  @override
  State<NotificationVaultScreen> createState() => _NotificationVaultScreenState();
}

class _NotificationVaultScreenState extends State<NotificationVaultScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final bloc = context.read<NotificationVaultBloc>();
    if (!bloc.state.loaded) {
      bloc.add(const NotificationVaultStarted());
    } else {
      _searchController.text = bloc.state.searchQuery;
      bloc.add(const NotificationVaultRefreshed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<NotificationVaultBloc>().add(const NotificationVaultRefreshed());
    }
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 140), () {
      if (!mounted) return;
      context.read<NotificationVaultBloc>().add(NotificationVaultSearchChanged(raw));
    });
  }

  void _clearSearch() {
    HapticFeedback.selectionClick();
    _searchDebounce?.cancel();
    _searchController.clear();
    context.read<NotificationVaultBloc>().add(const NotificationVaultSearchChanged(''));
  }

  Future<void> _copyText(BuildContext context, String text, String feedback) async {
    if (text.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.selectionClick();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(feedback)));
  }

  Future<void> _confirmClearAll(BuildContext context, int count) async {
    final bloc = context.read<NotificationVaultBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear notification history?'),
        content: Text(
          'Permanently delete all $count dismissed notifications stored on this device?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      bloc.add(const NotificationVaultCleared());
      HapticFeedback.mediumImpact();
    }
  }

  void _openSettingsSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider.value(
        value: context.read<NotificationVaultBloc>(),
        child: RepositoryProvider.value(
          value: context.read<NotificationVaultRepository>(),
          child: const _VaultSettingsSheet(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = context.watch<NotificationVaultBloc>().state;
    final repo = context.read<NotificationVaultRepository>();
    final canAddTile = canRequestAddTile(context);

    final heroValue = !state.hasAccess
        ? 'Access required'
        : (state.config.enabled ? 'Listening · Offline' : 'Capture paused');

    final heroDetail = !state.hasAccess
        ? 'Allow Notification Access so Switchly can capture dismissed alerts and OTPs strictly offline.'
        : state.config.enabled
            ? '${state.totalCount} saved locally · ${state.otpCount} OTP${state.otpCount == 1 ? '' : 's'} · Auto-deletes after ${state.config.retentionDays}d'
            : '${state.totalCount} saved locally · Tap Resume to keep capturing dismissed alerts.';

    Widget? heroAction;
    if (!state.hasAccess) {
      heroAction = FilledButton.icon(
        onPressed: () async {
          HapticFeedback.mediumImpact();
          await repo.openAccessSettings();
        },
        icon: const Icon(Symbols.notifications_active_rounded, size: 18),
        label: const Text('Grant notification access'),
      );
    } else if (!state.config.enabled) {
      heroAction = FilledButton.tonalIcon(
        onPressed: () {
          HapticFeedback.selectionClick();
          context.read<NotificationVaultBloc>().add(const NotificationVaultCaptureToggled(true));
        },
        icon: const Icon(Symbols.play_arrow_rounded, size: 18),
        label: const Text('Resume capture'),
      );
    } else if (canAddTile) {
      heroAction = const AddTileButton(notificationVaultTile);
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            toolbarHeight: 60,
            title: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Notification Vault'),
            ),
            actions: [
              IconButton(
                tooltip: 'Vault settings',
                icon: const Icon(Symbols.tune_rounded),
                onPressed: () => _openSettingsSheet(context),
              ),
              if (state.totalCount > 0)
                IconButton(
                  tooltip: 'Clear history',
                  icon: const Icon(Symbols.delete_sweep_rounded),
                  onPressed: () => _confirmClearAll(context, state.totalCount),
                ),
              IconButton(
                tooltip: 'How Quick Settings tiles work',
                icon: const Icon(Symbols.help_outline_rounded),
                onPressed: () => showAddTilesHelp(context),
              ),
              const SizedBox(width: 4),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            sliver: SliverList.list(
              children: [
                HeroStatusCard(
                  icon: Symbols.history_rounded,
                  label: 'On-device vault',
                  value: heroValue,
                  detail: heroDetail,
                  active: state.hasAccess && state.config.enabled,
                  busy: !state.loaded,
                  action: heroAction,
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      filled: false,
                      hintText: 'Search by app, keyword, or OTP...',
                      hintStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      prefixIcon: Icon(
                        Symbols.search_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      suffixIcon: state.searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Symbols.close_rounded, size: 18),
                              onPressed: _clearSearch,
                            )
                          : null,
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: SelectChip(
                          label: 'All (${state.totalCount})',
                          selected: state.selectedPackage == null && !state.otpOnly,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            final bloc = context.read<NotificationVaultBloc>();
                            bloc
                              ..add(const NotificationVaultOtpOnlyToggled(false))
                              ..add(const NotificationVaultAppFilterChanged(null));
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: SelectChip(
                          label: 'OTPs (${state.otpCount})',
                          selected: state.otpOnly,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            context
                                .read<NotificationVaultBloc>()
                                .add(NotificationVaultOtpOnlyToggled(!state.otpOnly));
                          },
                        ),
                      ),
                      for (final app in state.apps)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: SelectChip(
                            label: '${app.appName} (${app.count})',
                            selected: state.selectedPackage == app.packageName,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              final nextPkg =
                                  state.selectedPackage == app.packageName ? null : app.packageName;
                              context
                                  .read<NotificationVaultBloc>()
                                  .add(NotificationVaultAppFilterChanged(nextPkg));
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (state.loaded && state.entries.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyVaultState(
                hasAccess: state.hasAccess,
                hasActiveFilters: state.hasActiveFilters,
                onClearFilters: () {
                  _clearSearch();
                  context.read<NotificationVaultBloc>()
                    ..add(const NotificationVaultOtpOnlyToggled(false))
                    ..add(const NotificationVaultAppFilterChanged(null));
                },
                onGrantAccess: () => repo.openAccessSettings(),
              ),
            )
          else if (state.entries.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  state.hasActiveFilters ? 'Matching alerts' : 'Dismissed alerts',
                  subtitle: '${state.entries.length} shown · Stored strictly on your device',
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              sliver: SliverList.builder(
                itemCount: state.entries.length,
                itemBuilder: (context, index) {
                  final entry = state.entries[index];
                  return _VaultEntryCard(
                    key: ValueKey(entry.id),
                    entry: entry,
                    onTap: () => _showEntryDetails(context, entry),
                    onCopyOtp: entry.otpCode != null
                        ? () => _copyText(
                              context,
                              entry.otpCode!,
                              'Copied OTP ${entry.otpCode}',
                            )
                        : null,
                    onCopyAll: () => _copyText(
                      context,
                      entry.copyableText,
                      'Copied alert from ${entry.appName}',
                    ),
                    onDelete: () {
                      HapticFeedback.selectionClick();
                      context
                          .read<NotificationVaultBloc>()
                          .add(NotificationVaultEntryDeleted(entry.id));
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showEntryDetails(BuildContext context, VaultEntry entry) {
    final bloc = context.read<NotificationVaultBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final scheme = theme.colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    TileIcon(
                      entry.otpCode != null
                          ? Symbols.pin_rounded
                          : Symbols.notifications_rounded,
                      active: entry.otpCode != null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.appName,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${_formatExactTime(sheetCtx, entry.dismissedAt)} · ${entry.reasonLabel}',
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
                if (entry.title.isNotEmpty) ...[
                  SelectableText(
                    entry.title,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                ],
                if (entry.body.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: SelectableText(
                      entry.body,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                    ),
                  ),
                if (entry.channelName != null && entry.channelName!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Channel: ${entry.channelName}',
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Package: ${entry.packageName}',
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (entry.otpCode != null)
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          _copyText(context, entry.otpCode!, 'Copied OTP ${entry.otpCode}');
                        },
                        icon: const Icon(Symbols.pin_rounded, size: 18),
                        label: Text('Copy OTP ${entry.otpCode}'),
                      ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        _copyText(
                          context,
                          entry.copyableText,
                          'Copied alert from ${entry.appName}',
                        );
                      },
                      icon: const Icon(Symbols.content_copy_rounded, size: 18),
                      label: const Text('Copy text'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        bloc.add(NotificationVaultEntryDeleted(entry.id));
                      },
                      icon: Icon(Symbols.delete_rounded, size: 18, color: scheme.error),
                      label: Text('Delete', style: TextStyle(color: scheme.error)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VaultEntryCard extends StatelessWidget {
  const _VaultEntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onCopyAll,
    required this.onDelete,
    this.onCopyOtp,
  });

  final VaultEntry entry;
  final VoidCallback onTap;
  final VoidCallback onCopyAll;
  final VoidCallback onDelete;
  final VoidCallback? onCopyOtp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasOtp = entry.otpCode != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  TileIcon(
                    hasOtp ? Symbols.pin_rounded : Symbols.notifications_rounded,
                    active: hasOtp,
                    size: 38,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                entry.appName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (hasOtp) const StatusPill('OTP', highlighted: true),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${_formatRelativeTime(context, entry.dismissedAt)} · ${entry.reasonLabel}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy alert',
                    icon: const Icon(Symbols.content_copy_rounded, size: 19),
                    onPressed: onCopyAll,
                  ),
                  IconButton(
                    tooltip: 'Delete entry',
                    icon: Icon(Symbols.delete_outline_rounded, size: 20, color: scheme.onSurfaceVariant),
                    onPressed: onDelete,
                  ),
                ],
              ),
              if (entry.title.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
              if (entry.body.isNotEmpty) ...[
                SizedBox(height: entry.title.isNotEmpty ? 4 : 10),
                Text(
                  entry.body,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
              if (onCopyOtp != null) ...[
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: onCopyOtp,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: const Size(0, 36),
                  ),
                  icon: const Icon(Symbols.pin_rounded, size: 17),
                  label: Text('Copy OTP ${entry.otpCode}'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyVaultState extends StatelessWidget {
  const _EmptyVaultState({
    required this.hasAccess,
    required this.hasActiveFilters,
    required this.onClearFilters,
    required this.onGrantAccess,
  });

  final bool hasAccess;
  final bool hasActiveFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onGrantAccess;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (hasActiveFilters) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 80),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const TileIcon(Symbols.search_off_rounded, size: 68),
            const SizedBox(height: 18),
            Text('No matching notifications', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Try another keyword, clear app filters, or disable the OTP filter.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onClearFilters,
              child: const Text('Reset filters'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 80),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const TileIcon(Symbols.history_rounded, size: 68),
          const SizedBox(height: 18),
          Text(
            hasAccess ? 'No dismissed alerts yet' : 'Grant Notification Access',
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            hasAccess
                ? 'When you swipe away or clear a notification, Switchly archives it offline so you can search messages and recover OTPs anytime.'
                : 'Enable Notification Access to capture swiped-away notifications locally. Data stays 100% offline inside private app storage.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (!hasAccess) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onGrantAccess,
              icon: const Icon(Symbols.notifications_active_rounded, size: 18),
              label: const Text('Open Notification Access'),
            ),
          ],
        ],
      ),
    );
  }
}

class _VaultSettingsSheet extends StatelessWidget {
  const _VaultSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bloc = context.watch<NotificationVaultBloc>();
    final state = bloc.state;
    final config = state.config;
    final repo = context.read<NotificationVaultRepository>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Vault settings', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          Card(
            child: RockerListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: const Text('Capture dismissed alerts', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Record non-ongoing notifications when cleared or swiped away.'),
              value: config.enabled,
              onChanged: (val) {
                HapticFeedback.selectionClick();
                bloc.add(NotificationVaultCaptureToggled(val));
              },
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Auto-delete after',
            style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final days in const [1, 7, 30])
                SelectChip(
                  label: days == 1 ? '24 hours' : '$days days',
                  selected: config.retentionDays == days,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    bloc.add(NotificationVaultRetentionChanged(days));
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(Symbols.visibility_off_rounded, color: scheme.primary),
              title: const Text('Excluded apps', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                config.excludedPackages.isEmpty
                    ? 'Capturing from all apps'
                    : '${config.excludedPackages.length} app${config.excludedPackages.length == 1 ? '' : 's'} excluded',
              ),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () async {
                final updated = await showDialog<List<String>>(
                  context: context,
                  builder: (_) => _ExcludedAppsDialog(
                    repo: repo,
                    initiallyExcluded: config.excludedPackages.toSet(),
                  ),
                );
                if (updated != null && context.mounted) {
                  bloc.add(NotificationVaultExcludedAppsSaved(updated));
                }
              },
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Symbols.lock_rounded, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Stored locally in an offline SQLite vault. Never synced or sent anywhere.',
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExcludedAppsDialog extends StatefulWidget {
  const _ExcludedAppsDialog({
    required this.repo,
    required this.initiallyExcluded,
  });

  final NotificationVaultRepository repo;
  final Set<String> initiallyExcluded;

  @override
  State<_ExcludedAppsDialog> createState() => _ExcludedAppsDialogState();
}

class _ExcludedAppsDialogState extends State<_ExcludedAppsDialog> {
  late final Set<String> _excluded = {...widget.initiallyExcluded};
  List<VaultLaunchableApp> _apps = const [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final apps = await widget.repo.getLaunchableApps();
    if (!mounted) return;
    setState(() {
      _apps = apps;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? _apps
        : _apps
            .where((a) =>
                a.label.toLowerCase().contains(_query.trim().toLowerCase()) ||
                a.package.toLowerCase().contains(_query.trim().toLowerCase()))
            .toList();

    return AlertDialog(
      title: const Text('Excluded apps'),
      content: SizedBox(
        width: double.maxFinite,
        height: 360,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Filter apps...',
                      prefixIcon: Icon(Symbols.search_rounded, size: 18),
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('No apps found'))
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final app = filtered[i];
                              final isExcluded = _excluded.contains(app.package);
                              return CheckboxListTile(
                                value: isExcluded,
                                dense: true,
                                title: Text(app.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text(
                                  app.package,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      _excluded.add(app.package);
                                    } else {
                                      _excluded.remove(app.package);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_excluded.toList()..sort()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

String _formatRelativeTime(BuildContext context, DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);
  final loc = MaterialLocalizations.of(context);
  final clock = loc.formatTimeOfDay(
    TimeOfDay.fromDateTime(dt),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago · $clock';
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dt.year, dt.month, dt.day);
  if (target == today) return 'Today · $clock';
  if (target == today.subtract(const Duration(days: 1))) return 'Yesterday · $clock';
  return '${loc.formatShortDate(dt)} · $clock';
}

String _formatExactTime(BuildContext context, DateTime dt) {
  final loc = MaterialLocalizations.of(context);
  final clock = loc.formatTimeOfDay(
    TimeOfDay.fromDateTime(dt),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${loc.formatMediumDate(dt)} · $clock';
}
