import 'sound_effect.dart';

/// Plays the app's sounds. Until it has loaded, or if the device has no sound, it stays silent.
abstract interface class SoundPlayer {
  Future<void> load();

  /// Lets go of the audio output while the app is in the background. Sounds stay loaded, and
  /// the next one to play opens it again.
  Future<void> release();

  void play(SoundEffect effect);

  /// Clicks one notch of a slider, numbered from 0 to [SliderNotches.count].
  void playNotch(int notch);

  void setMuted({required bool muted});
}

/// Makes no sound. Used in tests and before the real player is attached.
class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  Future<void> load() async {}

  @override
  Future<void> release() async {}

  @override
  void play(SoundEffect effect) {}

  @override
  void playNotch(int notch) {}

  @override
  void setMuted({required bool muted}) {}
}
