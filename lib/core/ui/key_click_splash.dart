// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../sound/sfx.dart';

/// A soft ripple that also clicks like a mechanical key when the tap goes through.
///
/// Set as the theme's splash factory, it gives every button, list row, menu item and tab the
/// same key sound without each of them having to ask for it. A tap that turns into a scroll is
/// cancelled, so it stays silent.
class KeyClickSplashFactory extends InteractiveInkFeatureFactory {
  const KeyClickSplashFactory();

  @override
  InteractiveInkFeature create({
    required MaterialInkController controller,
    required RenderBox referenceBox,
    required Offset position,
    required Color color,
    required TextDirection textDirection,
    bool containedInkWell = false,
    RectCallback? rectCallback,
    BorderRadius? borderRadius,
    ShapeBorder? customBorder,
    double? radius,
    VoidCallback? onRemoved,
  }) {
    return _KeyClickRipple(
      controller: controller,
      referenceBox: referenceBox,
      position: position,
      color: color,
      containedInkWell: containedInkWell,
      rectCallback: rectCallback,
      borderRadius: borderRadius,
      customBorder: customBorder,
      radius: radius,
      onRemoved: onRemoved,
      textDirection: textDirection,
    );
  }
}

class _KeyClickRipple extends InkRipple {
  _KeyClickRipple({
    required super.controller,
    required super.referenceBox,
    required super.position,
    required super.color,
    required super.textDirection,
    super.containedInkWell,
    super.rectCallback,
    super.borderRadius,
    super.customBorder,
    super.radius,
    super.onRemoved,
  });

  var _clicked = false;

  @override
  void confirm() {
    if (!_clicked) {
      _clicked = true;
      Sfx.key();
    }
    super.confirm();
  }
}

/// Keeps a subtree's ink silent, for controls that make a sound of their own.
class QuietInk extends StatelessWidget {
  const QuietInk({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.splashFactory is! KeyClickSplashFactory) return child;
    return Theme(
      data: theme.copyWith(splashFactory: InkRipple.splashFactory),
      child: child,
    );
  }
}
