// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../ui/inset_decoration.dart';
import '../ui/stamp_colors.dart';

/// Compact label badge, e.g. "Active", "Recommended", "On". When [highlighted] it is a small lit
/// display with green phosphor writing, like the readouts on QR Stamp.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    if (highlighted) {
      return Container(
        padding: const EdgeInsets.fromLTRB(6, 2, 6, 2),
        decoration: InsetDecoration(
          radius: 3,
          color: c.tube,
          insets: const [BoxShadow(offset: Offset(0, 1), blurRadius: 0.9)],
        ),
        child: Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontFamily: AppFonts.readout,
            fontSize: 15,
            height: 1,
            color: c.phosphor,
            shadows: [Shadow(color: c.phosphor.withValues(alpha: 0.55), blurRadius: 4)],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 6, 3),
      decoration: BoxDecoration(
        color: c.field,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: c.lineStrong, width: 0.8),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 10,
              height: 1.15,
              color: c.muted,
            ),
      ),
    );
  }
}
