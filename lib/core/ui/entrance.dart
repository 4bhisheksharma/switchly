import 'package:flutter/widgets.dart';

import 'app_motion.dart';

/// Fades its child in as it slides into place, when it first appears and whenever [active] turns
/// true again.
class Entrance extends StatefulWidget {
  const Entrance({
    required this.child,
    required this.duration,
    this.from = Offset.zero,
    this.fromScale = 1,
    this.curve = Curves.easeOut,
    this.active = true,
    super.key,
  });

  final Widget child;
  final Duration duration;

  /// How far from its place the child starts, in logical pixels.
  final Offset from;
  final double fromScale;
  final Curve curve;
  final bool active;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: widget.duration);
  late final _progress = CurvedAnimation(parent: _controller, curve: widget.curve);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) _play();
  }

  @override
  void didUpdateWidget(Entrance old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _play();
  }

  void _play() {
    if (AppMotion.isReduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        final left = 1 - _progress.value;
        return Opacity(
          opacity: _progress.value.clamp(0, 1),
          child: Transform.translate(
            offset: widget.from * left,
            child: Transform.scale(scale: 1 + (widget.fromScale - 1) * left, child: child),
          ),
        );
      },
    );
  }
}
