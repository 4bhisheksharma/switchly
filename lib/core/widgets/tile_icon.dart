// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../ui/keys.dart';
import '../ui/stamp_colors.dart';
import 'latch_keys.dart';

/// A small mechanical key cap carrying an icon. When [active] it is latched down with its red
/// lamp lit, like a cassette-deck key.
class TileIcon extends StatelessWidget {
  const TileIcon(this.icon, {super.key, this.active = false, this.size = 42});

  final IconData icon;
  final bool active;

  /// Width and height, including the side of the key below it.
  final double size;

  static const double _travel = 2;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    final radius = size * 0.2;
    return SizedBox.square(
      dimension: size,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        // Raised, its side shows below; latched, it sits lower and its side is almost hidden.
        padding: EdgeInsets.only(top: active ? 1.5 : 0, bottom: active ? 0.5 : _travel),
        child: DecoratedBox(
          decoration: active
              ? latchKeyFace(c, latched: true, radius: radius)
              : KeyColors.plain(c).face(radius: radius, edge: _travel),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: active ? size * 0.1 : 0),
                child: Icon(
                  icon,
                  size: size * 0.46,
                  fill: active ? 1 : 0,
                  color: c.keyText,
                ),
              ),
              if (active)
                Positioned(
                  bottom: size * 0.09,
                  child: LatchLamp(isLit: true, width: size * 0.34),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
