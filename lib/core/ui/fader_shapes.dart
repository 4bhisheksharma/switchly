import 'dart:ui' show lerpDouble;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'stamp_colors.dart';

/// Slider parts drawn like a mixing-desk fader: a dark slot with scale marks, lit red up to a
/// ribbed cap. Set through [SliderThemeData], so every [Slider] gets them.

class FaderTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  const FaderTrackShape(this.colors);

  final StampColors colors;

  static const double _slotHeight = 6;
  static const double _markHeight = 16;
  static const _marks = 10;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    final track = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final canvas = context.canvas;
    final middle = track.center.dy;
    final marks = Paint()..color = colors.faderMark;
    final spacing = (track.width - _slotHeight * 2) / _marks;
    for (var i = 0; i <= _marks; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          track.left + _slotHeight + i * spacing,
          middle - _markHeight / 2,
          1,
          _markHeight,
        ),
        marks,
      );
    }
    final lit = textDirection == TextDirection.ltr
        ? Rect.fromLTRB(track.left, middle - 1, thumbCenter.dx, middle + 1)
        : Rect.fromLTRB(thumbCenter.dx, middle - 1, track.right, middle + 1);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            track.left,
            middle - _slotHeight / 2,
            track.right,
            middle + _slotHeight / 2,
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = colors.soot,
      )
      ..drawRect(lit, Paint()..color = isEnabled ? colors.tomato : colors.keyLampOff);
  }
}

class FaderThumbShape extends SliderComponentShape {
  const FaderThumbShape(this.colors);

  final StampColors colors;

  static const double capWidth = 13;
  static const double capHeight = 22;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(capWidth, capHeight);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    // Grows a little while it is held, like a cap under a finger.
    final scale = lerpDouble(1, 1.16, activationAnimation.value)!;
    final box = Rect.fromCenter(center: Offset.zero, width: capWidth, height: capHeight);
    final shape = RRect.fromRectAndRadius(box, const Radius.circular(3));
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..drawRRect(
        shape.shift(const Offset(0, 2)),
        const BoxShadow(color: Color(0x66000000), blurRadius: 2.6).toPaint(),
      )
      ..drawRRect(shape.inflate(1), Paint()..color = colors.soot)
      ..save()
      ..clipRRect(shape)
      ..drawRect(box, Paint()..color = colors.faderRib);
    final light = Paint()..color = const Color(0xFFFBFCFA);
    for (var x = box.left; x < box.right; x += 3) {
      canvas.drawRect(Rect.fromLTWH(x, box.top, 1, capHeight), light);
    }
    final enabled = enableAnimation.value > 0.5;
    canvas
      ..drawRect(
        Rect.fromLTWH(box.left + 5, box.top, 3, capHeight),
        Paint()..color = enabled ? colors.tomato : colors.keyLampOff,
      )
      ..restore()
      ..restore();
  }
}
