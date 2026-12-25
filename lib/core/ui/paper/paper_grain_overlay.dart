// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../stamp_colors.dart';
import 'paper_texture.dart';

/// Lays QR Stamp's paper grain over the whole app, so every page, card and sheet looks printed.
///
/// It is drawn on its own layer that never repaints, takes no touches and is hidden from screen
/// readers. It is left out when the person asks their phone for high contrast.
class PaperGrainOverlay extends StatefulWidget {
  const PaperGrainOverlay({super.key, required this.child});

  final Widget child;

  /// One grain for the whole app: working it out takes a moment, so it is done once.
  static final texture = PaperTexture();

  @override
  State<PaperGrainOverlay> createState() => _PaperGrainOverlayState();
}

class _PaperGrainOverlayState extends State<PaperGrainOverlay> {
  late final Future<void> _loading = PaperGrainOverlay.texture.load();

  @override
  Widget build(BuildContext context) {
    final strength = StampColors.of(context).grain;
    final skip = MediaQuery.highContrastOf(context) || strength <= 0;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (!skip)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: FutureBuilder(
                  future: _loading,
                  builder: (context, loading) {
                    if (loading.connectionState != ConnectionState.done || loading.hasError) {
                      return const SizedBox.shrink();
                    }
                    return RepaintBoundary(
                      child: CustomPaint(
                        painter: _GrainPainter(PaperGrainOverlay.texture, strength),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter(this.texture, this.strength);

  final PaperTexture texture;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, texture.paint(strength: strength));

  @override
  bool shouldRepaint(_GrainPainter old) => old.texture != texture || old.strength != strength;
}
