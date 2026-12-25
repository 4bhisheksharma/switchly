// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../sound/sfx.dart';
import '../ui/inset_decoration.dart';
import '../ui/pressable.dart';
import '../ui/stamp_colors.dart';

/// One choice in [LatchKeys].
class LatchOption<T> {
  const LatchOption({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Mechanical keys that latch down one at a time, like a cassette deck, from QR Stamp. Used in
/// place of a single-choice `SegmentedButton`.
class LatchKeys<T> extends StatelessWidget {
  const LatchKeys({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.height = 42,
  });

  static const _leastFlex = 9;

  final List<LatchOption<T>> options;
  final T value;

  /// Null when nothing can be chosen.
  final ValueChanged<T>? onChanged;
  final String? semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final c = StampColors.of(context);
    final track = Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(3, 3, 3, 6),
      decoration: InsetDecoration(
        radius: 8,
        color: c.soot,
        insets: const [BoxShadow(offset: Offset(0, 2), blurRadius: 2.6)],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          for (final option in options)
            Expanded(
              // Longer words get wider keys.
              flex: _leastFlex + option.label.length + (option.icon == null ? 0 : 3),
              child: _LatchKey(
                label: option.label,
                icon: option.icon,
                isLatched: option.value == value,
                colors: c,
                onPressed: onChanged == null
                    ? null
                    : () {
                        if (option.value == value) return;
                        Sfx.latch();
                        onChanged(option.value);
                      },
              ),
            ),
        ],
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Opacity(opacity: onChanged == null ? 0.45 : 1, child: track),
    );
  }
}

class _LatchKey extends StatelessWidget {
  const _LatchKey({
    required this.label,
    required this.icon,
    required this.isLatched,
    required this.colors,
    required this.onPressed,
  });

  static const double _latchedTravel = 2;
  static const double _fullTravel = 3;

  final String label;
  final IconData? icon;
  final bool isLatched;
  final StampColors colors;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final text = Theme.of(context).textTheme.labelLarge?.copyWith(color: c.keyText, height: 1);
    return Pressable(
      onPressed: onPressed,
      builder: (context, state) {
        final rest = isLatched ? _latchedTravel : 0.0;
        final down = rest + (_fullTravel - rest) * state.travel;
        return Semantics(
          inMutuallyExclusiveGroup: true,
          checked: isLatched,
          button: true,
          label: label,
          excludeSemantics: true,
          child: Transform.translate(
            offset: Offset(0, down),
            child: ControlOutline(
              color: state.isFocused ? c.focus : null,
              radius: 5,
              gap: 1,
              child: DecoratedBox(
                decoration: latchKeyFace(c, latched: isLatched),
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned.fill(
                      left: 4,
                      right: 4,
                      bottom: 7,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 5,
                            children: [
                              if (icon != null)
                                Icon(icon, size: 15, color: c.keyText, fill: isLatched ? 1 : 0),
                              Text(label, style: text, maxLines: 1),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: LatchLamp(isLit: isLatched),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The face of a latch key: raised, or latched down and shaded by its own edges.
Decoration latchKeyFace(StampColors c, {required bool latched, double radius = 5}) => latched
    ? InsetDecoration(
        radius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.keyPressedTop, c.keyPressedBottom],
        ),
        shadows: [BoxShadow(color: c.keyEdge, offset: const Offset(0, 1))],
        insets: const [BoxShadow(color: Color(0x47000000), offset: Offset(0, 2), blurRadius: 2.6)],
      )
    : InsetDecoration(
        radius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.keyTop, c.keyBottom],
        ),
        shadows: [BoxShadow(color: c.keyEdge, offset: const Offset(0, 3))],
        insets: [BoxShadow(color: c.keyShine, offset: const Offset(0, 1))],
      );

/// The light at the foot of a latch key.
class LatchLamp extends StatelessWidget {
  const LatchLamp({super.key, required this.isLit, this.width = 16});

  final bool isLit;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: width,
      height: 3,
      decoration: BoxDecoration(
        color: isLit ? c.tomato : c.keyLampOff,
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: isLit ? c.tomato : c.tomato.withValues(alpha: 0),
            blurRadius: 4.3,
          ),
        ],
      ),
    );
  }
}
