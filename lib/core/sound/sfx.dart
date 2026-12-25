import 'package:flutter/foundation.dart';

import 'sound_effect.dart';
import 'sound_player.dart';

/// The app's interface sounds, reachable from anywhere, including the theme's ink splashes.
///
/// Silent until [attach] is called, so tests and previews make no sound.
abstract final class Sfx {
  static SoundPlayer _player = const SilentSoundPlayer();
  static bool _silencedByRinger = false;

  /// The person's choice in Settings, for widgets that show it.
  static final enabledListenable = ValueNotifier<bool>(true);

  static void attach(SoundPlayer player) {
    _player = player;
    _apply();
  }

  /// The person's choice in Settings.
  static bool get enabled => enabledListenable.value;

  static set enabled(bool value) {
    enabledListenable.value = value;
    _apply();
  }

  /// The phone is on silent or vibrate, so the clicks stay quiet too.
  static set silencedByRinger(bool value) {
    _silencedByRinger = value;
    _apply();
  }

  static bool get audible => enabled && !_silencedByRinger;

  static void _apply() => _player.setMuted(muted: !audible);

  static void play(SoundEffect effect) => _player.play(effect);

  static void key() => _player.play(SoundEffect.key);

  static void latch() => _player.play(SoundEffect.latch);

  static void rocker() => _player.play(SoundEffect.rocker);

  static void notch(int notch) => _player.playNotch(notch);
}

/// Clicks as a slider passes its notches.
class NotchClicker {
  /// Fast drags skip notches instead of turning into a buzz.
  static const _minGap = Duration(milliseconds: 32);

  final _sinceLast = Stopwatch();
  int? _last;

  /// Call with each new position, from 0 to 1.
  void moveTo(double position) {
    final notch = SliderNotches.nearest(position);
    if (notch == _last || (_sinceLast.isRunning && _sinceLast.elapsed < _minGap)) return;
    _last = notch;
    _sinceLast
      ..reset()
      ..start();
    Sfx.notch(notch);
  }
}
