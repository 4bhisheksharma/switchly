// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../sound/sfx.dart';
import '../ui/inset_decoration.dart';
import '../ui/key_click_splash.dart';
import '../ui/pressable.dart';
import '../ui/stamp_colors.dart';

/// An illuminated I/O rocker switch, from QR Stamp. Used in place of a Material [Switch], with
/// the same `value` and `onChanged`; null `onChanged` disables it.
class Rocker extends StatelessWidget {
  const Rocker({super.key, required this.value, required this.onChanged, this.label});

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// For screen readers, when nothing beside it names it.
  final String? label;

  static const double _width = 46;
  static const double _height = 24;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final c = StampColors.of(context);
    return Pressable(
      onPressed: onChanged == null
          ? null
          : () {
              Sfx.rocker();
              onChanged(!value);
            },
      builder: (context, state) => Semantics(
        toggled: value,
        enabled: onChanged != null,
        label: label,
        child: SizedBox(
          // A finger-sized target around the switch, the same room a Material switch takes.
          width: 60,
          height: 48,
          child: Center(
            child: ControlOutline(
              color: state.isFocused ? c.focus : null,
              radius: 6,
              child: Opacity(
                opacity: onChanged == null ? 0.45 : 1,
                child: _RockerBody(isOn: value, colors: c),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RockerBody extends StatelessWidget {
  const _RockerBody({required this.isOn, required this.colors});

  final bool isOn;
  final StampColors colors;

  @override
  Widget build(BuildContext context) {
    final letter = TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      height: 1,
      color: isOn ? const Color(0xFFFFFFFF) : const Color(0xFFE9B5AD),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      width: Rocker._width,
      height: Rocker._height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.soot,
        borderRadius: BorderRadius.circular(6),
        boxShadow: isOn ? const [BoxShadow(color: Color(0x80FF5A3C), blurRadius: 6.1)] : null,
      ),
      child: DecoratedBox(
        decoration: isOn ? _lit : _dark,
        child: MediaQuery.withNoTextScaling(
          child: Row(
            children: [
              for (final mark in const ['I', 'O'])
                Expanded(child: Center(child: Text(mark, style: letter))),
            ],
          ),
        ),
      ),
    );
  }

  // The shaded side is the one that is pressed in.
  static const _lit = InsetDecoration(
    radius: 3,
    gradient: LinearGradient(colors: [Color(0xFFFF7D5C), Color(0xFFFF4E34), Color(0xFFD93A22)]),
    insets: [
      BoxShadow(color: Color(0x66000000), offset: Offset(8, 0), blurRadius: 5.2, spreadRadius: -5),
    ],
  );
  static const _dark = InsetDecoration(
    radius: 3,
    gradient: LinearGradient(colors: [Color(0xFF5A1A13), Color(0xFF8F2A1E), Color(0xFF7A2318)]),
    insets: [
      BoxShadow(
        color: Color(0x59FFFFFF),
        offset: Offset(-8, 0),
        blurRadius: 5.2,
        spreadRadius: -5,
      ),
    ],
  );
}

/// A list row with a [Rocker] at its end, in place of a Material `SwitchListTile`. Tapping
/// anywhere on the row flips it.
class RockerListTile extends StatelessWidget {
  const RockerListTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding,
    this.isThreeLine,
    this.dense,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? title;
  final Widget? subtitle;

  /// Shown at the start, like `SwitchListTile.secondary`.
  final Widget? secondary;
  final EdgeInsetsGeometry? contentPadding;
  final bool? isThreeLine;
  final bool? dense;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return MergeSemantics(
      child: QuietInk(
        child: ListTile(
          contentPadding: contentPadding,
          isThreeLine: isThreeLine,
          dense: dense,
          enabled: onChanged != null,
          leading: secondary,
          title: title,
          subtitle: subtitle,
          trailing: Rocker(value: value, onChanged: onChanged),
          onTap: onChanged == null
              ? null
              : () {
                  Sfx.rocker();
                  onChanged(!value);
                },
        ),
      ),
    );
  }
}
