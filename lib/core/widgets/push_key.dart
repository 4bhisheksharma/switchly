// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../sound/sfx.dart';
import '../ui/keys.dart';
import '../ui/pressable.dart';
import '../ui/stamp_colors.dart';

/// A mechanical push key from QR Stamp: it travels down when pressed and clicks.
class PushKey extends StatelessWidget {
  const PushKey({
    super.key,
    required this.onPressed,
    required this.child,
    this.semanticLabel,
    this.primary = false,
    this.width,
    this.height = 42,
    this.radius = 7,
  });

  final VoidCallback? onPressed;
  final Widget child;

  /// What the key does, for screen readers, when its face does not say.
  final String? semanticLabel;

  /// Red, for the main action.
  final bool primary;
  final double? width;

  /// Includes the side of the key below it.
  final double height;
  final double radius;

  static const double _travel = 3;

  @override
  Widget build(BuildContext context) {
    final onPressed = this.onPressed;
    final c = StampColors.of(context);
    final enabled = onPressed != null;
    final foreground = primary ? Colors.white : (enabled ? c.keyText : c.keyTextOff);
    return Pressable(
      onPressed: enabled
          ? () {
              Sfx.key();
              onPressed();
            }
          : null,
      builder: (context, state) => Semantics(
        button: true,
        label: semanticLabel,
        child: SizedBox(
          width: width,
          height: height,
          child: ControlOutline(
            color: state.isFocused ? c.focus : null,
            radius: radius,
            child: KeyFaceAt(
              colors: primary ? KeyColors.primary(c) : KeyColors.plain(c),
              down: state.travel,
              radius: radius,
              travel: _travel,
              dimmed: primary && !enabled,
              child: Center(
                child: IconTheme.merge(
                  data: IconThemeData(color: foreground),
                  child: DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: foreground),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
