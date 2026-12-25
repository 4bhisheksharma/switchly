// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/widgets/select_chip.dart';
import '../data/data_pack_models.dart';
import '../../../core/widgets/rocker_switch.dart';
import '../../../core/widgets/latch_keys.dart';

/// Common validity periods for Nepali prepaid packs.
const packValidityPresets = [1, 3, 7, 15, 28, 30];

/// Bottom sheet to set up or edit a pack. Returns the new config, or null if cancelled.
Future<DataPackConfig?> showDataPackEditor(
  BuildContext context, {
  DataPackConfig? initial,
  DateTime Function()? now,
}) {
  return showModalBottomSheet<DataPackConfig>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DataPackEditor(initial: initial, now: now ?? DateTime.now),
  );
}

class DataPackEditor extends StatefulWidget {
  const DataPackEditor({super.key, this.initial, required this.now});

  final DataPackConfig? initial;
  final DateTime Function() now;

  @override
  State<DataPackEditor> createState() => _DataPackEditorState();
}

class _DataPackEditorState extends State<DataPackEditor> {
  late final TextEditingController _name;
  late final TextEditingController _size;
  late final TextEditingController _days;
  late bool _gb;
  late int _validity;
  late DateTime _started;
  late bool _autoRenew;
  String? _sizeError;
  String? _daysError;

  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    _name = TextEditingController(text: c?.name ?? '');
    final total = c?.totalBytes ?? 0;
    _gb = total == 0 || total >= kGB;
    _size = TextEditingController(text: total == 0 ? '' : _trim(total / (_gb ? kGB : kMB)));
    _validity = c?.validityDays ?? 30;
    _days = TextEditingController(text: packValidityPresets.contains(_validity) ? '' : '$_validity');
    _started = c != null ? DateTime.fromMillisecondsSinceEpoch(c.startedAt) : widget.now();
    _autoRenew = c?.autoRenew ?? false;
  }

  static String _trim(double v) {
    final s = v.toStringAsFixed(2);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  void dispose() {
    _name.dispose();
    _size.dispose();
    _days.dispose();
    super.dispose();
  }

  void _save() {
    final amount = parseAmount(_size.text);
    final customDays = int.tryParse(_days.text.trim());
    final days = _days.text.trim().isEmpty ? _validity : (customDays ?? 0);
    setState(() {
      _sizeError = amount == null ? 'Enter the pack size, e.g. 10' : null;
      _daysError = days < 1 || days > 366 ? 'Enter 1 to 366 days' : null;
    });
    if (_sizeError != null || _daysError != null) return;

    final base = widget.initial;
    final total = (amount! * (_gb ? kGB : kMB)).round();
    final startedAt = _started.millisecondsSinceEpoch;
    // A different size, start or validity is a different pack: drop the old correction.
    final samePack = base != null &&
        base.totalBytes == total &&
        base.startedAt == startedAt &&
        base.validityDays == days &&
        base.autoRenew == _autoRenew;
    final config = DataPackConfig(
      name: _name.text.trim(),
      totalBytes: total,
      startedAt: startedAt,
      validityDays: days,
      autoRenew: _autoRenew,
      alertsEnabled: base?.alertsEnabled ?? true,
      alertPercent: base?.alertPercent ?? 80,
      adjustmentBytes: samePack ? base.adjustmentBytes : 0,
      adjustmentCycleStart: samePack ? base.adjustmentCycleStart : 0,
    );
    Navigator.of(context).pop(config);
  }

  Future<void> _pickStart() async {
    final now = widget.now();
    // An auto-renewing pack can have started long ago; the picker needs its date in range.
    final yearAgo = now.subtract(const Duration(days: 366));
    final date = await showDatePicker(
      context: context,
      initialDate: _started.isAfter(now) ? now : _started,
      firstDate: _started.isBefore(yearAgo) ? _started : yearAgo,
      lastDate: now,
      helpText: 'When did the pack start?',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_started),
      helpText: 'Start time',
    );
    if (time == null || !mounted) return;
    var picked = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (picked.isAfter(now)) picked = now;
    setState(() => _started = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);
    final now = widget.now();
    final isToday = _started.year == now.year && _started.month == now.month && _started.day == now.day;
    final startedLabel =
        '${isToday ? 'Today' : loc.formatMediumDate(_started)}, ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(_started))}';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.initial == null ? 'Set up data pack' : 'Edit data pack',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Enter what you bought. Switchly counts mobile data from the start time.',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('pack-size'),
                    controller: _size,
                    autofocus: widget.initial == null,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    decoration: InputDecoration(labelText: 'Pack size', errorText: _sizeError),
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: SizedBox(
                    width: 112,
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
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Valid for', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in packValidityPresets)
                  SelectChip(
                    label: d == 1 ? '1 day' : '$d days',
                    selected: _days.text.trim().isEmpty && _validity == d,
                    onTap: () => setState(() {
                      _validity = d;
                      _days.clear();
                      _daysError = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('pack-days'),
              controller: _days,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Other (days)',
                errorText: _daysError,
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Symbols.event_rounded),
              title: const Text('Started'),
              subtitle: Text(startedLabel),
              trailing: TextButton(onPressed: _pickStart, child: const Text('Change')),
            ),
            RockerListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Renews automatically'),
              subtitle: const Text('Starts again with the full amount at the end of each period.'),
              value: _autoRenew,
              onChanged: (v) => setState(() => _autoRenew = v),
            ),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Name (optional)', hintText: 'e.g. Ncell 30-day'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _save, child: const Text('Save')),
            ),
          ],
        ),
      ),
    );
  }
}
