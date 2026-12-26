import 'dart:math';
import 'dart:typed_data';

/// The grain of the paper, worked out the same way as on the website so that both look alike.
abstract final class PaperGrain {
  /// Pixels along one side of the seamless tile.
  static const side = 360;

  static const _fibres = 230;

  /// Opacity of the deepest shading.
  static const _maxShade = 0.13;

  /// Shades are rounded to this many steps, which keeps exported images small.
  static const _shadeSteps = 10;

  /// One see-through tile, to lay over any colour. Four bytes per pixel: red, green, blue and
  /// opacity, with the colours already multiplied by the opacity.
  static Uint8List draw() {
    final random = _repeatableRandom(1840);
    final heights = Float32List(side * side);
    _addBumps(heights, cells: 24, strength: 0.5, random: random);
    _addBumps(heights, cells: 90, strength: 0.8, random: random);
    _addBumps(heights, cells: 180, strength: 0.8, random: random);
    _addFibres(heights, random);
    return _light(heights);
  }

  static int _wrap(int value) => value % side;

  /// Adds soft bumps that repeat without a seam. [cells] is how many fit across the tile.
  static void _addBumps(
    Float32List heights, {
    required int cells,
    required double strength,
    required double Function() random,
  }) {
    final lattice = Float32List(cells * cells);
    for (var i = 0; i < lattice.length; i++) {
      lattice[i] = random();
    }
    double ease(double t) => t * t * (3 - 2 * t);
    for (var y = 0; y < side; y++) {
      final gridY = y / side * cells;
      final row = gridY.floor();
      final down = ease(gridY - row);
      final nextRow = (row + 1) % cells;
      for (var x = 0; x < side; x++) {
        final gridX = x / side * cells;
        final col = gridX.floor();
        final across = ease(gridX - col);
        final nextCol = (col + 1) % cells;
        final top =
            lattice[row * cells + col] * (1 - across) + lattice[row * cells + nextCol] * across;
        final bottom =
            lattice[nextRow * cells + col] * (1 - across) +
            lattice[nextRow * cells + nextCol] * across;
        heights[y * side + x] += (top * (1 - down) + bottom * down) * strength;
      }
    }
  }

  /// Adds short curved strands pressed into the surface.
  static void _addFibres(Float32List heights, double Function() random) {
    for (var i = 0; i < _fibres; i++) {
      var x = random() * side;
      var y = random() * side;
      var angle = random() * pi * 2;
      final bend = (random() - 0.5) * 0.12;
      final length = 14 + random() * 34;
      final strength = (random() < 0.5 ? -1 : 1) * (0.25 + random() * 0.35);
      for (var step = 0; step < length; step++) {
        heights[_wrap(y.floor()) * side + _wrap(x.floor())] += strength;
        x += cos(angle);
        y += sin(angle);
        angle += bend;
      }
    }
  }

  /// Light from the top left: slopes facing it brighten and slopes facing away darken.
  static Uint8List _light(Float32List heights) {
    final pixels = Uint8List(side * side * 4);
    double height(int x, int y) => heights[_wrap(y) * side + _wrap(x)];
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final slope = height(x + 1, y + 1) - height(x - 1, y - 1);
        final shade = min(1, slope.abs());
        final opacity = ((shade * _shadeSteps).round() / _shadeSteps * _maxShade * 255).round();
        final index = (y * side + x) * 4;
        pixels.fillRange(index, index + 3, slope > 0 ? opacity : 0);
        pixels[index + 3] = opacity;
      }
    }
    return pixels;
  }

  /// Gives the same numbers every time, so the paper looks the same on every visit.
  static double Function() _repeatableRandom(int seed) {
    const bits = 0xFFFFFFFF;
    var state = seed;
    return () {
      state = (state + 0x6D2B79F5) & bits;
      var t = _multiply(state ^ (state >>> 15), 1 | state);
      t = ((t + _multiply(t ^ (t >>> 7), 61 | t)) & bits) ^ t;
      return (t ^ (t >>> 14)) / (bits + 1);
    };
  }

  /// The lowest 32 bits of a product, in two halves: whole numbers on the web are only exact up to
  /// 53 bits, and the full product needs 64.
  static int _multiply(int a, int b) {
    final low = (a & 0xFFFF) * b;
    final high = ((a >>> 16) * b) & 0xFFFF;
    return (low + high * 0x10000) & 0xFFFFFFFF;
  }
}
