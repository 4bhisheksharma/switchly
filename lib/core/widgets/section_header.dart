// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../ui/stamp_colors.dart';

/// A heading above a group of cards, in QR Stamp's sign lettering, with optional supporting text.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = StampColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppFonts.sign,
                      fontSize: 14.5,
                      height: 1.2,
                      color: c.ink,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(color: c.muted, height: 1.35),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
