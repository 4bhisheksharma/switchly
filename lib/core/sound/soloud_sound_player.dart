import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'sound_effect.dart';
import 'sound_player.dart';

class SoLoudSoundPlayer implements SoundPlayer {
  /// Small enough that a click is heard as the finger lands.
  static const _bufferSize = 1024;

  /// How long the audio output stays open after the last click. Long enough that a run of taps
  /// does not wait for it to start again each time; short enough that an idle app holds nothing.
  static const _idleTimeout = Duration(seconds: 20);

  final _engine = SoLoud.instance;
  final _effects = <SoundEffect, AudioSource>{};
  final _notches = <int, AudioSource>{};
  bool _muted = false;

  /// Loading and releasing run one after the other, never at the same time.
  Future<void> _queue = Future.value();

  @override
  Future<void> load() => _queue = _queue.then((_) => _load());

  @override
  Future<void> release() => _queue = _queue.then((_) => _release());

  Future<void> _load() async {
    if (_engine.isInitialized) return;
    try {
      _engine.setAudioDeviceIdleTimeout(_idleTimeout);
      await _engine.init(bufferSize: _bufferSize);
      _applyVolume();
      await Future.wait([
        for (final effect in SoundEffect.values)
          _engine.loadAsset(effect.asset).then((source) => _effects[effect] = source),
        for (var notch = 0; notch <= SliderNotches.count; notch++)
          _engine.loadAsset(SliderNotches.asset(notch)).then((source) => _notches[notch] = source),
      ]);
    } on Object catch (error) {
      // Sound is a nicety: the app works the same without it.
      debugPrint('Sounds could not be loaded: $error');
    }
  }

  /// Closes the audio output, keeping the sounds loaded. The next click opens it again.
  Future<void> _release() async {
    try {
      if (_engine.isInitialized) await _engine.stopAudioDevice(force: true);
    } on Object catch (error) {
      debugPrint('The audio output could not be closed: $error');
    }
  }

  @override
  void play(SoundEffect effect) => _play(_effects[effect]);

  @override
  void playNotch(int notch) => _play(_notches[notch]);

  @override
  void setMuted({required bool muted}) {
    _muted = muted;
    if (_engine.isInitialized) _applyVolume();
  }

  void _applyVolume() => _engine.setGlobalVolume(_muted ? 0 : 1);

  void _play(AudioSource? source) {
    if (_muted || source == null || !_engine.isInitialized) return;
    try {
      _engine.play(source);
    } on Object catch (error) {
      debugPrint('A sound could not be played: $error');
    }
  }
}
