// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'stamp_colors.dart';

/// The navigation bar's selection, drawn as a cassette-deck key latched down, with its red lamp
/// lit underneath. Used as [NavigationBarThemeData.indicatorShape] with a clear indicator colour.
class LatchIndicatorBorder extends ShapeBorder {
  const LatchIndicatorBorder(this.colors, {this.radius = 8});

  final StampColors colors;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  RRect _shape(Rect rect) => RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_shape(rect));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_shape(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (rect.isEmpty) return;
    final shape = _shape(rect);
    // The slot the key sits in, then the key, pressed in.
    canvas
      ..drawRRect(shape.inflate(1), Paint()..color = colors.soot)
      ..drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.keyPressedTop, colors.keyPressedBottom],
          ).createShader(rect),
      )
      ..save()
      ..clipRRect(shape);
    // Its own top edge shades it, as it sits lower than the deck.
    canvas
      ..drawDRRect(
        RRect.fromRectAndRadius(rect.inflate(8), Radius.zero),
        shape.shift(const Offset(0, 2)),
        const BoxShadow(color: Color(0x47000000), blurRadius: 2.6).toPaint(),
      )
      ..restore();

    final lamp = Rect.fromCenter(
      center: Offset(rect.center.dx, rect.bottom - 3.5),
      width: 16,
      height: 3,
    );
    final lampShape = RRect.fromRectAndRadius(lamp, const Radius.circular(2));
    canvas
      ..drawRRect(lampShape, BoxShadow(color: colors.tomato, blurRadius: 4.3).toPaint())
      ..drawRRect(lampShape, Paint()..color = colors.tomato);
  }

  @override
  ShapeBorder scale(double t) => LatchIndicatorBorder(colors, radius: radius * t);

  @override
  bool operator ==(Object other) =>
      other is LatchIndicatorBorder && other.colors == colors && other.radius == radius;

  @override
  int get hashCode => Object.hash(colors, radius);
}
