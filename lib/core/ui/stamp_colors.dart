// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// The "paper and keys" palette, taken from QR Stamp: paper pages, mechanical keys, red lamps and
/// green lit displays. The light set is QR Stamp's own; the dark set is the same deck in soot.
@immutable
class StampColors extends ThemeExtension<StampColors> {
  const StampColors({
    required this.page,
    required this.surface,
    required this.field,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.muted,
    required this.good,
    required this.warn,
    required this.bad,
    required this.focus,
    required this.soot,
    required this.keyTop,
    required this.keyBottom,
    required this.keyEdge,
    required this.keyText,
    required this.keyTextOff,
    required this.keyLampOff,
    required this.keyPressedTop,
    required this.keyPressedBottom,
    required this.keyShine,
    required this.keyRim,
    required this.tomato,
    required this.tomatoTop,
    required this.tomatoBottom,
    required this.tomatoEdge,
    required this.faderMark,
    required this.faderRib,
    required this.tube,
    required this.phosphor,
    required this.grain,
  });

  static const light = StampColors(
    page: Color(0xFFF5F3EE),
    surface: Color(0xFFFDFCFA),
    field: Color(0xFFEBE9E3),
    line: Color(0xFFDCD9D1),
    lineStrong: Color(0xFFC4C0B6),
    ink: Color(0xFF16191D),
    muted: Color(0xFF57564F),
    good: Color(0xFF1A7A48),
    warn: Color(0xFFA15C00),
    bad: Color(0xFFB3261E),
    focus: Color(0xFF2F62FF),
    soot: Color(0xFF211A20),
    keyTop: Color(0xFFFBFCFA),
    keyBottom: Color(0xFFD9DDD7),
    keyEdge: Color(0xFF8B918A),
    keyText: Color(0xFF211A20),
    keyTextOff: Color(0xFF8D938C),
    keyLampOff: Color(0xFFA3AAA2),
    keyPressedTop: Color(0xFFD9DDD6),
    keyPressedBottom: Color(0xFFE9ECE7),
    keyShine: Color(0xFFFFFFFF),
    keyRim: Color(0x29211A20),
    tomato: Color(0xFFCF3426),
    tomatoTop: Color(0xFFDD4B3A),
    tomatoBottom: Color(0xFFC43022),
    tomatoEdge: Color(0xFF7D1A10),
    faderMark: Color(0xFFA5ABA4),
    faderRib: Color(0xFFAEB4AD),
    tube: Color(0xFF0B1812),
    phosphor: Color(0xFF8DFFB2),
    grain: 0.5,
  );

  static const dark = StampColors(
    page: Color(0xFF151215),
    surface: Color(0xFF1E1A1D),
    field: Color(0xFF2A2529),
    line: Color(0xFF342E32),
    lineStrong: Color(0xFF4A4347),
    ink: Color(0xFFEDEAE3),
    muted: Color(0xFFA39E95),
    good: Color(0xFF4CC38A),
    warn: Color(0xFFE0A040),
    bad: Color(0xFFFF6B5E),
    focus: Color(0xFF7C9BFF),
    soot: Color(0xFF0B080A),
    keyTop: Color(0xFF3C363B),
    keyBottom: Color(0xFF2B262A),
    keyEdge: Color(0xFF070506),
    keyText: Color(0xFFEDEAE3),
    keyTextOff: Color(0xFF6F686D),
    keyLampOff: Color(0xFF4D464B),
    keyPressedTop: Color(0xFF221E21),
    keyPressedBottom: Color(0xFF2C272B),
    keyShine: Color(0x24FFFFFF),
    keyRim: Color(0x66000000),
    tomato: Color(0xFFE5402F),
    tomatoTop: Color(0xFFE2503E),
    tomatoBottom: Color(0xFFC43022),
    tomatoEdge: Color(0xFF5E130B),
    faderMark: Color(0xFF5C555A),
    faderRib: Color(0xFF8E948D),
    tube: Color(0xFF0B1812),
    phosphor: Color(0xFF8DFFB2),
    grain: 0.32,
  );

  /// The page everything sits on.
  final Color page;

  /// Cards and fields.
  final Color surface;
  final Color field;
  final Color line;
  final Color lineStrong;
  final Color ink;
  final Color muted;

  final Color good;
  final Color warn;
  final Color bad;
  final Color focus;

  /// The dark slot that keys and faders sit in.
  final Color soot;

  final Color keyTop;
  final Color keyBottom;

  /// The side of a key, seen below it.
  final Color keyEdge;
  final Color keyText;
  final Color keyTextOff;
  final Color keyLampOff;
  final Color keyPressedTop;
  final Color keyPressedBottom;

  /// The light catching the top edge of a key.
  final Color keyShine;

  /// A thin outline around a plain key.
  final Color keyRim;

  final Color tomato;
  final Color tomatoTop;
  final Color tomatoBottom;
  final Color tomatoEdge;

  final Color faderMark;
  final Color faderRib;

  /// Lit displays: a dark tube with green phosphor.
  final Color tube;
  final Color phosphor;

  /// How strongly the paper grain shows, from 0 to 1.
  final double grain;

  static StampColors of(BuildContext context) =>
      Theme.of(context).extension<StampColors>() ?? light;

  @override
  StampColors copyWith() => this;

  @override
  StampColors lerp(StampColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return StampColors(
      page: c(page, other.page),
      surface: c(surface, other.surface),
      field: c(field, other.field),
      line: c(line, other.line),
      lineStrong: c(lineStrong, other.lineStrong),
      ink: c(ink, other.ink),
      muted: c(muted, other.muted),
      good: c(good, other.good),
      warn: c(warn, other.warn),
      bad: c(bad, other.bad),
      focus: c(focus, other.focus),
      soot: c(soot, other.soot),
      keyTop: c(keyTop, other.keyTop),
      keyBottom: c(keyBottom, other.keyBottom),
      keyEdge: c(keyEdge, other.keyEdge),
      keyText: c(keyText, other.keyText),
      keyTextOff: c(keyTextOff, other.keyTextOff),
      keyLampOff: c(keyLampOff, other.keyLampOff),
      keyPressedTop: c(keyPressedTop, other.keyPressedTop),
      keyPressedBottom: c(keyPressedBottom, other.keyPressedBottom),
      keyShine: c(keyShine, other.keyShine),
      keyRim: c(keyRim, other.keyRim),
      tomato: c(tomato, other.tomato),
      tomatoTop: c(tomatoTop, other.tomatoTop),
      tomatoBottom: c(tomatoBottom, other.tomatoBottom),
      tomatoEdge: c(tomatoEdge, other.tomatoEdge),
      faderMark: c(faderMark, other.faderMark),
      faderRib: c(faderRib, other.faderRib),
      tube: c(tube, other.tube),
      phosphor: c(phosphor, other.phosphor),
      grain: grain + (other.grain - grain) * t,
    );
  }
}

extension StampColorsContext on BuildContext {
  StampColors get stamp => StampColors.of(this);
}
