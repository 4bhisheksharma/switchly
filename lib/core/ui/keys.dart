import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_motion.dart';
import 'inset_decoration.dart';
import 'stamp_colors.dart';

/// The colours of one mechanical key.
@immutable
class KeyColors {
  const KeyColors({
    required this.top,
    required this.bottom,
    required this.edge,
    required this.shine,
    this.rim,
  });

  /// The grey key used for most buttons.
  factory KeyColors.plain(StampColors c) => KeyColors(
    top: c.keyTop,
    bottom: c.keyBottom,
    edge: c.keyEdge,
    shine: c.keyShine,
    rim: c.keyRim,
  );

  /// The red key for the main action.
  factory KeyColors.primary(StampColors c) => KeyColors(
    top: c.tomatoTop,
    bottom: c.tomatoBottom,
    edge: c.tomatoEdge,
    shine: const Color(0x59FFFFFF),
  );

  /// A key in any colour, lit from above like the others.
  factory KeyColors.tinted(Color base) {
    final hsl = HSLColor.fromColor(base);
    Color shade(double by) =>
        hsl.withLightness((hsl.lightness + by).clamp(0.0, 1.0)).toColor().withValues(alpha: 1);
    return KeyColors(
      top: shade(0.05),
      bottom: shade(-0.04),
      edge: shade(-0.30),
      shine: const Color(0x4DFFFFFF),
    );
  }

  final Color top;
  final Color bottom;

  /// The side of the key, seen below it.
  final Color edge;

  /// The light catching its top edge.
  final Color shine;

  /// A thin outline, for keys that are pale against the page.
  final Color? rim;

  /// The key's face. [edge] is how much of its side still shows below it.
  Decoration face({required double radius, required double edge}) => InsetDecoration(
    radius: radius,
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, bottom],
    ),
    shadows: [
      BoxShadow(color: const Color(0x33000000), offset: Offset(0, edge + 2), blurRadius: 2.6),
      if (rim case final rim?) BoxShadow(color: rim, spreadRadius: 1),
      BoxShadow(color: this.edge, offset: Offset(0, edge)),
    ],
    insets: [BoxShadow(color: shine, offset: const Offset(0, 1))],
  );
}

/// A key that travels down while [pressed], and always goes all the way down before coming back
/// up, so a quick tap shows too. It takes [travel] more room below it for its side.
class KeyFace extends StatefulWidget {
  const KeyFace({
    super.key,
    required this.colors,
    required this.pressed,
    required this.child,
    this.radius = 7,
    this.travel = 3,
    this.dimmed = false,
  });

  final KeyColors colors;
  final bool pressed;
  final double radius;
  final double travel;

  /// Faded, for a coloured key that cannot be pressed.
  final bool dimmed;
  final Widget child;

  @override
  State<KeyFace> createState() => _KeyFaceState();
}

class _KeyFaceState extends State<KeyFace> with SingleTickerProviderStateMixin {
  late final _travel = AnimationController(vsync: this, duration: AppMotion.press);

  @override
  void initState() {
    super.initState();
    if (widget.pressed) _travel.value = 1;
  }

  @override
  void didUpdateWidget(KeyFace old) {
    super.didUpdateWidget(old);
    if (widget.pressed == old.pressed) return;
    if (widget.pressed) {
      _travel.forward();
    } else {
      unawaited(
        _travel.forward().then((_) {
          if (mounted && !widget.pressed) _travel.reverse();
        }),
      );
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _travel,
      child: widget.child,
      builder: (context, child) => KeyFaceAt(
        colors: widget.colors,
        down: _travel.value,
        radius: widget.radius,
        travel: widget.travel,
        dimmed: widget.dimmed,
        child: child!,
      ),
    );
  }
}

/// A key face drawn [down] of the way through its travel, from 0 to 1.
class KeyFaceAt extends StatelessWidget {
  const KeyFaceAt({
    super.key,
    required this.colors,
    required this.down,
    required this.child,
    this.radius = 7,
    this.travel = 3,
    this.dimmed = false,
  });

  final KeyColors colors;
  final double down;
  final double radius;
  final double travel;
  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final face = Container(
      margin: EdgeInsets.only(bottom: travel),
      transform: Matrix4.translationValues(0, down * (travel - 1), 0),
      decoration: colors.face(radius: radius, edge: travel + (1 - travel) * down),
      child: child,
    );
    return dimmed ? Opacity(opacity: 0.5, child: face) : face;
  }
}

/// The shape of a Material button drawn as a key. The button's own colour is only filled in the
/// band that the key face always covers, at rest and pressed, so it never shows around the key.
class KeyShape extends OutlinedBorder {
  const KeyShape({this.radius = 7, this.travel = 3, super.side});

  final double radius;
  final double travel;

  Rect _band(Rect rect) => Rect.fromLTRB(
    rect.left,
    rect.top + travel,
    rect.right,
    math.max(rect.top + travel, rect.bottom - travel),
  );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(RRect.fromRectAndRadius(_band(rect), Radius.circular(radius)));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  KeyShape copyWith({BorderSide? side}) =>
      KeyShape(radius: radius, travel: travel, side: side ?? this.side);

  @override
  ShapeBorder scale(double t) =>
      KeyShape(radius: radius * t, travel: travel * t, side: side.scale(t));

  @override
  bool operator ==(Object other) =>
      other is KeyShape && other.radius == radius && other.travel == travel && other.side == side;

  @override
  int get hashCode => Object.hash(radius, travel, side);
}

/// What kind of key a Material button is drawn as.
enum KeyKind {
  /// Red for a filled button, grey for a tonal one, or the colour the button was given.
  filled,

  /// Grey, or the colour the button was given.
  plain,
}

/// Draws Material buttons as mechanical keys, through [ButtonStyle.backgroundBuilder].
///
/// A colour set on the button itself (`styleFrom(backgroundColor: ...)`) is kept: the primary
/// colour gives the red key, another opaque colour tints the key, and a see-through one gives a
/// grey key.
ButtonLayerBuilder keyButtonBuilder(StampColors c, KeyKind kind, {required ColorScheme scheme}) {
  return (context, states, child) {
    final pressed = states.contains(WidgetState.pressed);
    final disabled = states.contains(WidgetState.disabled);
    final label = child ?? const SizedBox();
    final widget = context.widget;
    final own = widget is ButtonStyleButton ? widget.style?.backgroundColor?.resolve(states) : null;
    if (own != null) {
      if (own == scheme.primary) return _redKey(c, pressed: pressed, disabled: disabled, label);
      final opaque = own.a >= 0.99;
      return KeyFace(
        colors: opaque ? KeyColors.tinted(own) : KeyColors.plain(c),
        pressed: pressed,
        dimmed: disabled && opaque,
        child: label,
      );
    }
    if (kind == KeyKind.plain) {
      return KeyFace(colors: KeyColors.plain(c), pressed: pressed, child: label);
    }
    // A filled button's text is on-primary; a tonal one's is not.
    return Builder(
      builder: (context) {
        final foreground = DefaultTextStyle.of(context).style.color;
        if (!disabled && foreground == scheme.onPrimary) {
          return _redKey(c, pressed: pressed, disabled: false, label);
        }
        return KeyFace(colors: KeyColors.plain(c), pressed: pressed, child: label);
      },
    );
  };
}

/// The red key always carries white writing, as on QR Stamp.
Widget _redKey(StampColors c, Widget label, {required bool pressed, required bool disabled}) =>
    KeyFace(
      colors: KeyColors.primary(c),
      pressed: pressed,
      dimmed: disabled,
      child: IconTheme.merge(
        data: const IconThemeData(color: Colors.white),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: label,
        ),
      ),
    );

/// A flat shape painted like a key cap, for buttons that cannot travel, such as the floating
/// action button: its side shows below it and light catches its top edge.
class KeyCapBorder extends OutlinedBorder {
  const KeyCapBorder({
    required this.edge,
    required this.shine,
    this.radius = 12,
    this.travel = 3,
    super.side,
  });

  final Color edge;
  final Color shine;
  final double radius;
  final double travel;

  RRect _face(Rect rect) => RRect.fromRectAndRadius(
    Rect.fromLTRB(rect.left, rect.top, rect.right, math.max(rect.top, rect.bottom - travel)),
    Radius.circular(radius),
  );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_face(rect));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final face = _face(rect);
    final below = Path.combine(
      PathOperation.difference,
      Path()..addRRect(face.shift(Offset(0, travel))),
      Path()..addRRect(face),
    );
    final top = Path.combine(
      PathOperation.difference,
      Path()..addRRect(face),
      Path()..addRRect(face.shift(const Offset(0, 1))),
    );
    canvas
      ..drawPath(below, Paint()..color = edge)
      ..drawPath(top, Paint()..color = shine);
  }

  @override
  KeyCapBorder copyWith({BorderSide? side}) => KeyCapBorder(
    edge: edge,
    shine: shine,
    radius: radius,
    travel: travel,
    side: side ?? this.side,
  );

  @override
  ShapeBorder scale(double t) => KeyCapBorder(
    edge: edge,
    shine: shine,
    radius: radius * t,
    travel: travel * t,
    side: side.scale(t),
  );

  @override
  bool operator ==(Object other) =>
      other is KeyCapBorder &&
      other.edge == edge &&
      other.shine == shine &&
      other.radius == radius &&
      other.travel == travel &&
      other.side == side;

  @override
  int get hashCode => Object.hash(edge, shine, radius, travel, side);
}
