import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'paper_grain.dart';

/// Paper grain that any drawing can lay over itself. The page and the stamp share one.
class PaperTexture {
  /// Side of one tile, in scene units or logical pixels.
  static const double tileSide = 300;

  /// One seamless tile, to be drawn [tileSide] wide. Only usable after [load].
  late final Image tile;
  late final ImageShader _shader;
  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    // Working out the grain takes long enough to hold up the first screen, so it is done in the
    // background, except on the web, which has no isolates.
    final decoded = Completer<Image>();
    decodeImageFromPixels(
      await compute(_drawGrain, null),
      PaperGrain.side,
      PaperGrain.side,
      PixelFormat.rgba8888,
      decoded.complete,
    );
    tile = await decoded.future;
    const scale = tileSide / PaperGrain.side;
    _shader = ImageShader(
      tile,
      TileMode.repeated,
      TileMode.repeated,
      (Float64List(16)
        ..[0] = scale
        ..[5] = scale
        ..[10] = 1
        ..[15] = 1),
      filterQuality: FilterQuality.medium,
    );
  }

  /// A paint that covers a shape in grain. Only usable after [load].
  Paint paint({double strength = 1, BlendMode blendMode = BlendMode.srcOver}) => Paint()
    ..shader = _shader
    ..color = Color.fromRGBO(0, 0, 0, strength)
    ..blendMode = blendMode;
}

Uint8List _drawGrain(void _) => PaperGrain.draw();
