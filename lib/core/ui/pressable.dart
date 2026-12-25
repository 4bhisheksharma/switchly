import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app_motion.dart';

/// What a [Pressable] is going through, for drawing it.
class PressState {
  const PressState({required this.travel, required this.isHeld, required this.isFocused});

  /// How far down it is, from 0 to 1.
  final double travel;

  /// Whether a finger is on it, or a mouse is over it.
  final bool isHeld;

  /// Whether it was reached with a keyboard, so it needs an outline.
  final bool isFocused;
}

/// The behaviour that every button-like control shares: taps, mouse, keyboard and screen readers.
/// How it looks is up to [builder], which also describes it to screen readers.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.onPressed,
    required this.builder,
    this.autofocus = false,
    super.key,
  });

  /// Null when it cannot be pressed.
  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, PressState state) builder;

  /// Whether a keyboard starts here when a dialog opens.
  final bool autofocus;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  late final _travel = AnimationController(vsync: this, duration: AppMotion.press);
  var _isDown = false;
  var _isHovered = false;
  var _isFocused = false;

  void _press() {
    setState(() => _isDown = true);
    _travel.forward();
  }

  /// Goes all the way down before coming back up, so that a quick tap can be seen too.
  void _release() {
    setState(() => _isDown = false);
    unawaited(
      _travel.forward().then((_) {
        if (!_isDown) _travel.reverse();
      }),
    );
  }

  @override
  void didUpdateWidget(Pressable old) {
    super.didUpdateWidget(old);
    if (widget.onPressed == null && _isDown) {
      _isDown = false;
      _travel.value = 0;
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    final isEnabled = onPressed != null;
    return MergeSemantics(
      child: Semantics(
        enabled: isEnabled,
        onTap: onPressed,
        child: FocusableActionDetector(
          enabled: isEnabled,
          autofocus: widget.autofocus,
          mouseCursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
          onShowFocusHighlight: (isFocused) => setState(() => _isFocused = isFocused),
          onShowHoverHighlight: (isHovered) => setState(() => _isHovered = isHovered),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onPressed?.call()),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapDown: isEnabled ? (_) => _press() : null,
            onTapUp: isEnabled ? (_) => _release() : null,
            onTapCancel: isEnabled ? _release : null,
            onTap: onPressed,
            child: AnimatedBuilder(
              animation: _travel,
              builder: (context, _) => widget.builder(
                context,
                PressState(
                  travel: _travel.value,
                  isHeld: _isDown || _isHovered,
                  isFocused: _isFocused,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlines a control that is chosen or has the keyboard's attention. It takes up no room.
class ControlOutline extends StatelessWidget {
  const ControlOutline({
    required this.color,
    required this.radius,
    required this.child,
    this.gap = 2,
    super.key,
  });

  static const double _width = 2;

  /// Null for no outline.
  final Color? color;

  /// Corner radius of the control itself.
  final double radius;

  /// Space between the control and its outline.
  final double gap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        child,
        if (color case final color?)
          Positioned.fill(
            left: -gap - _width,
            top: -gap - _width,
            right: -gap - _width,
            bottom: -gap - _width,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: color, width: _width),
                  borderRadius: BorderRadius.circular(radius + gap + _width),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
