// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../sound/sfx.dart';
import '../ui/pressable.dart';
import '../ui/stamp_colors.dart';
import 'latch_keys.dart';

/// A single-choice key for quick option rows: it latches down with its lamp lit when chosen.
/// Tapping the chosen one does nothing.
class SelectChip extends StatelessWidget {
  const SelectChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const double _latchedTravel = 2;
  static const double _fullTravel = 3;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: c.keyText,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
        );
    return Pressable(
      onPressed: () {
        if (selected) return;
        Sfx.latch();
        onTap();
      },
      builder: (context, state) {
        final rest = selected ? _latchedTravel : 0.0;
        final down = rest + (_fullTravel - rest) * state.travel;
        return Semantics(
          button: true,
          selected: selected,
          label: label,
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.only(bottom: _fullTravel),
            child: Transform.translate(
              offset: Offset(0, down),
              child: ControlOutline(
                color: state.isFocused ? c.focus : null,
                radius: 5,
                gap: 1,
                child: DecoratedBox(
                  decoration: latchKeyFace(c, latched: selected),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Text(label, style: style, maxLines: 1),
                        LatchLamp(isLit: selected, width: 14),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
