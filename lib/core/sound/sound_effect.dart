/// Every sound in the app: the mechanical keys, latches, rockers and fader notches of the
/// "paper and keys" look. Rendered from the QR Stamp sound set.
enum SoundEffect {
  /// A push key bottoming out, then springing back.
  key('key'),

  /// A cassette-deck key catching on its latch.
  latch('latch'),

  /// A heavy rocker switch snapping over.
  rocker('rocker');

  const SoundEffect(this._file);

  final String _file;

  String get asset => 'assets/audio/$_file.wav';
}

/// The clicks of a slider: one for each notch along it, rising in pitch.
abstract final class SliderNotches {
  /// Notches along the full length. There is one more sound than this, as both ends click.
  static const count = 24;

  static String asset(int notch) => 'assets/audio/notch_${notch.toString().padLeft(2, '0')}.wav';

  /// The notch nearest to a position from 0 to 1.
  static int nearest(double position) => (position.clamp(0.0, 1.0) * count).round();
}
