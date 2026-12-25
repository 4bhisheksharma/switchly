import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// A [BoxDecoration] that can also have shadows on its inside, which make it look pressed in.
class InsetDecoration extends Decoration {
  const InsetDecoration({
    required this.radius,
    required this.insets,
    this.color,
    this.gradient,
    this.shadows,
  });

  final double radius;
  final Color? color;
  final Gradient? gradient;

  /// Shadows around the outside, painted first to last with the last on top.
  final List<BoxShadow>? shadows;

  /// Shadows cast onto the surface by its own edges.
  final List<BoxShadow> insets;

  BoxDecoration get _surface => BoxDecoration(
    color: color,
    gradient: gradient,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: shadows,
  );

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _InsetPainter(this, onChanged);
}

class _InsetPainter extends BoxPainter {
  _InsetPainter(this._decoration, super.onChanged)
    : _surface = _decoration._surface.createBoxPainter(onChanged);

  final InsetDecoration _decoration;
  final BoxPainter _surface;

  /// The blurred insets as an image, because blurring them again for every frame is slow.
  ui.Image? _blurred;
  Size? _blurredSize;
  double? _blurredRatio;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    _surface.paint(canvas, offset, configuration);
    final size = configuration.size!;
    if (size.isEmpty) return;
    if (_decoration.insets.every((shadow) => shadow.blurRadius == 0)) {
      return _paintInsets(canvas, offset & size);
    }
    final ratio = configuration.devicePixelRatio ?? 1;
    if (size != _blurredSize || ratio != _blurredRatio) {
      _blurred?.dispose();
      _blurred = _drawBlurred(size, ratio);
      _blurredSize = size;
      _blurredRatio = ratio;
    }
    final image = _blurred!;
    final pixels = Size(image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(
      image,
      Offset.zero & pixels,
      offset & pixels / ratio,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  ui.Image _drawBlurred(Size size, double ratio) {
    final recorder = ui.PictureRecorder();
    _paintInsets(Canvas(recorder)..scale(ratio), Offset.zero & size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync((size.width * ratio).ceil(), (size.height * ratio).ceil());
    picture.dispose();
    return image;
  }

  void _paintInsets(Canvas canvas, Rect box) {
    final edge = RRect.fromRectAndRadius(box, Radius.circular(_decoration.radius));
    canvas
      ..save()
      ..clipRRect(edge);
    for (final shadow in _decoration.insets) {
      // Everything outside the edge casts the shadow, so what is painted is a thick frame.
      final reach = shadow.blurRadius * 2 + shadow.offset.distance + 1;
      canvas.drawDRRect(
        RRect.fromRectAndRadius(edge.outerRect.inflate(reach), Radius.zero),
        edge.shift(shadow.offset).deflate(shadow.spreadRadius),
        shadow.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  void dispose() {
    _surface.dispose();
    _blurred?.dispose();
    super.dispose();
  }
}
