// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/tiles/tile_catalog.dart';
import '../../../core/widgets/hero_status_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/select_chip.dart';
import '../../../core/widgets/tile_icon.dart';
import '../../public_mode/presentation/widgets/public_mode_guard.dart';
import '../../setup/presentation/add_tiles.dart';
import '../bloc/data_pack_cubit.dart';
import '../data/data_pack_models.dart';
import 'data_pack_editor.dart';
import '../../../core/widgets/rocker_switch.dart';
import '../../../core/widgets/latch_keys.dart';

/// Data left in the user's pack, which apps used it, and the one-tap balance check.
class DataPackScreen extends StatefulWidget {
  const DataPackScreen({super.key});

  @override
  State<DataPackScreen> createState() => _DataPackScreenState();
}

class _DataPackScreenState extends State<DataPackScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DataPackCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DataPackCubit>().state;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => context.read<DataPackCubit>().load(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              toolbarHeight: 60,
              title: const Text('Data pack & balance'),
              actions: [
                if (state.hasPack)
                  PopupMenuButton<String>(
                    onSelected: (v) => _onMenu(context, v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit pack')),
                      PopupMenuItem(value: 'remove', child: Text('Remove pack')),
                    ],
                  ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 48),
              sliver: SliverList.list(
                children: [
                  _PackHero(state: state),
                  if (state.hasPack && state.status != null && state.hasUsageAccess) ...[
                    _PackStats(status: state.status!),
                    const SizedBox(height: 8),
                    _CorrectionCard(state: state),
                  ],
                  if (!isHiddenByPublicMode(context, 'balance_check')) ...[
                    const SectionHeader(
                      'Balance check',
                      subtitle: 'Sends your operator\'s balance code in the background and shows the reply.',
                    ),
                    _BalanceCard(state: state),
                  ],
                  if (state.hasPack) ...[
                    const SectionHeader('Alerts', subtitle: 'A notification when data runs low, runs out, or expires within a day.'),
                    _AlertsCard(config: state.config!, notificationsAllowed: state.notificationsAllowed),
                  ],
                  if (state.hasPack && state.hasUsageAccess) ...[
                    const SectionHeader('Used by', subtitle: 'Mobile data per app since this pack started.'),
                    _AppsCard(apps: state.apps),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onMenu(BuildContext context, String value) async {
    final cubit = context.read<DataPackCubit>();
    if (value == 'edit') {
      final updated = await showDataPackEditor(context, initial: cubit.state.config);
      if (updated != null) await cubit.savePack(updated);
    } else if (value == 'remove') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Remove data pack?'),
          content: const Text('The tile and alerts stop until you set up a pack again.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
          ],
        ),
      );
      if (ok == true) await cubit.deletePack();
    }
  }
}

class _PackHero extends StatelessWidget {
  const _PackHero({required this.state});

  final DataPackState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DataPackCubit>();
    final canAdd = canRequestAddTile(context);

    if (!state.loading && !state.hasUsageAccess) {
      return HeroStatusCard(
        icon: Symbols.data_usage_rounded,
        label: 'Data pack',
        value: 'Usage access needed',
        detail: 'Android only shares mobile data usage with apps you allow in Usage access. '
            'Everything is counted on this phone and never leaves it.',
        action: FilledButton.icon(
          onPressed: cubit.openUsageAccess,
          icon: const Icon(Symbols.lock_open_rounded, size: 20),
          label: const Text('Allow usage access'),
        ),
      );
    }

    final config = state.config;
    final status = state.status;
    if (config == null || status == null) {
      return HeroStatusCard(
        icon: Symbols.data_usage_rounded,
        label: 'Data pack',
        value: state.loading ? 'Loading…' : 'No pack set up',
        busy: state.loading,
        detail: 'Enter your pack size and validity to see what\'s left from Quick Settings.',
        action: state.loading
            ? null
            : FilledButton.icon(
                key: const Key('setup-pack'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final config = await showDataPackEditor(context);
                  if (config == null) return;
                  await cubit.savePack(config);
                  // Alerts are on by default, and Android 13+ drops them without permission.
                  if (cubit.state.notificationsAllowed) return;
                  messenger.showSnackBar(SnackBar(
                    content: const Text('Allow notifications to get low data alerts.'),
                    action: SnackBarAction(label: 'Allow', onPressed: cubit.requestNotifications),
                  ));
                },
                icon: const Icon(Symbols.add_rounded, size: 20),
                label: const Text('Set up pack'),
              ),
      );
    }

    final loc = MaterialLocalizations.of(context);
    final expiry = DateTime.fromMillisecondsSinceEpoch(status.expiresAt);
    final expiryText = '${loc.formatMediumDate(expiry)}, ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(expiry))}';
    final String value;
    final String detail;
    if (status.expired) {
      value = 'Expired';
      detail = 'Ended $expiryText. Renew when you buy it again.';
    } else if (status.usedUp) {
      value = 'Used up';
      detail = 'All ${formatDataBytes(status.totalBytes)} used. ${_days(status.daysLeft)} left on the pack.';
    } else {
      value = '${formatDataBytes(status.remainingBytes)} left';
      detail = 'of ${formatDataBytes(status.totalBytes)} · ${_days(status.daysLeft)} left · until $expiryText';
    }
    final active = !status.expired && !status.usedUp;

    return HeroStatusCard(
      icon: Symbols.data_usage_rounded,
      label: config.displayName,
      value: value,
      detail: detail,
      active: active,
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            // The text below says the same; on its own this reads as a stray number in TalkBack.
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: status.fractionUsed,
                minHeight: 8,
                color: status.percentUsed >= config.alertPercent ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('${status.percentUsed}% used', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (status.expired || status.usedUp)
                FilledButton.icon(
                  onPressed: () => _confirmRenew(context),
                  icon: const Icon(Symbols.autorenew_rounded, size: 20),
                  label: const Text('Renew now'),
                )
              else
                OutlinedButton.icon(
                  onPressed: () => _confirmRenew(context),
                  icon: const Icon(Symbols.autorenew_rounded, size: 18),
                  label: const Text('Bought again'),
                ),
              if (canAdd) const AddTileButton(dataPackTile),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRenew(BuildContext context) async {
    final cubit = context.read<DataPackCubit>();
    final config = cubit.state.config!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start a new pack now?'),
        content: Text(
          '${formatDataBytes(config.totalBytes)} for ${_days(config.validityDays)}, counted from now. '
          'Use Edit pack if you bought a different one.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Start')),
        ],
      ),
    );
    if (ok == true) await cubit.renew();
  }
}

String _days(int n) => n == 1 ? '1 day' : '$n days';

class _PackStats extends StatelessWidget {
  const _PackStats({required this.status});

  final DataPackStatus status;

  @override
  Widget build(BuildContext context) {
    Widget stat(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  stat('Used', formatDataBytes(status.usedBytes)),
                  stat('Per day', status.expired || status.usedUp ? '—' : formatDataBytes(status.dailyBudgetBytes)),
                  stat('Days left', '${status.daysLeft}'),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Android updates these numbers about every 30 minutes, so the latest use can take a while to show.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CorrectionCard extends StatelessWidget {
  const _CorrectionCard({required this.state});

  final DataPackState state;

  @override
  Widget build(BuildContext context) {
    final adjusted = state.config!.adjustmentBytes != 0 && state.config!.adjustmentCycleStart == state.status!.cycleStart;
    return Card(
      child: ListTile(
        leading: const TileIcon(Symbols.tune_rounded, size: 40),
        title: const Text('Doesn\'t match your operator?'),
        subtitle: Text(adjusted
            ? 'Corrected to your operator\'s figure. Tap to change it.'
            : 'Enter the data left that your operator shows.'),
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () => _showCorrectionDialog(context),
      ),
    );
  }

  Future<void> _showCorrectionDialog(BuildContext context) async {
    final cubit = context.read<DataPackCubit>();
    final bytes = await showDialog<int>(
      context: context,
      builder: (_) => _RemainingDialog(totalBytes: state.config!.totalBytes),
    );
    if (bytes != null) await cubit.correctRemaining(bytes);
  }
}

class _RemainingDialog extends StatefulWidget {
  const _RemainingDialog({required this.totalBytes});

  final int totalBytes;

  @override
  State<_RemainingDialog> createState() => _RemainingDialogState();
}

class _RemainingDialogState extends State<_RemainingDialog> {
  final _controller = TextEditingController();
  bool _gb = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim().replaceAll(',', '');
    final value = double.tryParse(text);
    if (value == null || value < 0) {
      setState(() => _error = 'Enter a number, e.g. 750');
      return;
    }
    final bytes = (value * (_gb ? kGB : kMB)).round();
    if (bytes > widget.totalBytes) {
      setState(() => _error = 'Your pack is only ${formatDataBytes(widget.totalBytes)}');
      return;
    }
    Navigator.pop(context, bytes);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Data left now'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('remaining-field'),
                  controller: _controller,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                  decoration: InputDecoration(errorText: _error, hintText: '750'),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 104,
                child: LatchKeys<bool>(
                  semanticLabel: 'Unit',
                  height: 48,
                  options: const [
                    LatchOption(value: false, label: 'MB'),
                    LatchOption(value: true, label: 'GB'),
                  ],
                  value: _gb,
                  onChanged: (gb) => setState(() => _gb = gb),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.state});

  final DataPackState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<DataPackCubit>();
    final carrier = state.carrier;
    final last = state.lastBalance;
    final good = state.lastGoodBalance;
    final hasCode = isValidUssdCode(state.balanceCode);

    if (!carrier.hasTelephony) {
      return const Card(
        child: ListTile(
          leading: TileIcon(Symbols.sim_card_alert_rounded, size: 40),
          title: Text('No mobile network on this device'),
          subtitle: Text('Balance checks need a phone with a SIM.'),
        ),
      );
    }

    final simText = [
      carrier.simName ?? (carrier.hasSim ? 'SIM' : 'No SIM detected'),
      if (state.balanceCode != null) 'Code ${state.balanceCode}',
    ].join(' · ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const TileIcon(Symbols.account_balance_wallet_rounded, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        good != null ? (good.summary ?? 'Reply received') : 'Balance',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(simText, style: theme.textTheme.bodySmall),
                      if (good != null && last?.ok == false)
                        Text('As of ${_when(context, good.checkedAt)}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Change code',
                  icon: const Icon(Symbols.edit_rounded, size: 20),
                  onPressed: () => _editCode(context),
                ),
              ],
            ),
            if (last != null) ...[
              const SizedBox(height: 12),
              _BalanceReply(result: last),
            ],
            if (!hasCode) ...[
              const SizedBox(height: 12),
              Text(
                'Switchly doesn\'t know your operator\'s balance code. Add it once and the tile does the rest '
                '(for example *400# for Nepal Telecom or *101# for Ncell).',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (!hasCode)
                  FilledButton.icon(
                    key: const Key('add-code'),
                    onPressed: () => _editCode(context),
                    icon: const Icon(Symbols.add_rounded, size: 20),
                    label: const Text('Add balance code'),
                  )
                else
                  FilledButton.icon(
                    key: const Key('check-balance'),
                    onPressed: state.checkingBalance
                        ? null
                        : () async {
                            HapticFeedback.selectionClick();
                            final messenger = ScaffoldMessenger.of(context);
                            await cubit.checkBalance();
                            if (cubit.state.hasCallPermission) return;
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(const SnackBar(
                                content: Text('Balance check needs the Phone permission to send the code.'),
                              ));
                          },
                    icon: state.checkingBalance
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Symbols.refresh_rounded, size: 20),
                    label: Text(state.checkingBalance
                        ? 'Checking…'
                        : state.hasCallPermission
                            ? 'Check now'
                            : 'Allow & check'),
                  ),
                if (last?.dataBytes != null && state.hasPack)
                  OutlinedButton(
                    onPressed: () => cubit.applyBalanceDataToPack(),
                    child: Text('Use ${last!.data} as data left'),
                  ),
                if (canRequestAddTile(context)) const AddTileButton(balanceCheckTile),
              ],
            ),
            if (hasCode && !state.hasCallPermission) ...[
              const SizedBox(height: 8),
              Text(
                'Android asks for the Phone permission because USSD codes are sent like a call. '
                'Switchly only sends the code shown above.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _editCode(BuildContext context) async {
    final cubit = context.read<DataPackCubit>();
    final code = await showDialog<String>(
      context: context,
      builder: (_) => _CodeDialog(
        initial: cubit.state.savedBalanceCode ?? cubit.state.balanceCode ?? '',
        presetName: cubit.state.carrier.presetName,
        presetCode: cubit.state.carrier.presetCode,
      ),
    );
    if (code != null) await cubit.saveBalanceCode(code);
  }
}

String _when(BuildContext context, DateTime time) {
  final loc = MaterialLocalizations.of(context);
  return '${loc.formatShortDate(time)}, ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(time))}';
}

class _BalanceReply extends StatelessWidget {
  const _BalanceReply({required this.result});

  final BalanceResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: result.ok ? colors.surfaceContainerHighest : colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            result.ok ? (result.raw.isEmpty ? '(Empty reply)' : result.raw) : (result.error ?? 'Check failed'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: result.ok ? colors.onSurface : colors.onErrorContainer,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            [
              _when(context, result.checkedAt),
              if (result.validity != null) 'Valid till ${result.validity}',
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: result.ok ? colors.onSurfaceVariant : colors.onErrorContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeDialog extends StatefulWidget {
  const _CodeDialog({required this.initial, this.presetName, this.presetCode});

  final String initial;
  final String? presetName;
  final String? presetCode;

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _controller.text.trim();
    if (!isValidUssdCode(code)) {
      setState(() => _error = 'Use a code like *400#');
      return;
    }
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Balance code'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('ussd-field'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9*#]'))],
            decoration: InputDecoration(hintText: '*400#', errorText: _error),
            onSubmitted: (_) => _submit(),
          ),
          if (widget.presetCode != null) ...[
            const SizedBox(height: 12),
            ActionChip(
              label: Text('${widget.presetName}: ${widget.presetCode}'),
              onPressed: () => setState(() {
                _controller.text = widget.presetCode!;
                _error = null;
              }),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({required this.config, required this.notificationsAllowed});

  final DataPackConfig config;
  final bool notificationsAllowed;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DataPackCubit>();
    return Card(
      child: Column(
        children: [
          RockerListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            secondary: const TileIcon(Symbols.notifications_active_rounded, size: 40),
            title: const Text('Low data alerts'),
            subtitle: Text('Warn at ${config.alertPercent}% used'),
            value: config.alertsEnabled,
            onChanged: (v) async {
              HapticFeedback.selectionClick();
              await cubit.setAlerts(enabled: v);
              if (v && !notificationsAllowed) await cubit.requestNotifications();
            },
          ),
          if (config.alertsEnabled && !notificationsAllowed)
            ListTile(
              leading: Icon(Symbols.notifications_off_rounded, color: Theme.of(context).colorScheme.error),
              title: const Text('Notifications are off'),
              subtitle: const Text('Alerts can\'t appear until you allow them.'),
              trailing: TextButton(onPressed: cubit.requestNotifications, child: const Text('Allow')),
            ),
          if (config.alertsEnabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in const [50, 70, 80, 90])
                    SelectChip(
                      label: '$p%',
                      selected: config.alertPercent == p,
                      onTap: () => cubit.setAlerts(percent: p),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AppsCard extends StatelessWidget {
  const _AppsCard({required this.apps});

  final List<AppDataUsage> apps;

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) {
      return const Card(
        child: ListTile(
          leading: TileIcon(Symbols.apps_rounded, size: 40),
          title: Text('No mobile data used yet'),
          subtitle: Text('Android updates these numbers about every 30 minutes.'),
        ),
      );
    }
    final max = apps.first.bytes <= 0 ? 1 : apps.first.bytes;
    return Card(
      child: Column(
        children: [
          for (final (i, app) in apps.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 72),
            ListTile(
              leading: app.icon != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(app.icon!, width: 40, height: 40, gaplessPlayback: true),
                    )
                  : const TileIcon(Symbols.android_rounded, size: 40),
              title: Text(app.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: ExcludeSemantics(child: LinearProgressIndicator(value: app.bytes / max, minHeight: 4)),
                ),
              ),
              trailing: Text(formatDataBytes(app.bytes)),
            ),
          ],
        ],
      ),
    );
  }
}
