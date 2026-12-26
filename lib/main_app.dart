import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app/app.dart';
import 'core/app/theme.dart';
import 'core/platform/qs_channel.dart';
import 'core/sound/sfx.dart';
import 'core/sound/soloud_sound_player.dart';
import 'features/settings/sound_settings.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);

  final sounds = SoLoudSoundPlayer();
  Sfx.attach(sounds);
  runApp(SwitchlyApp(channel: QsChannel()));

  // The first screen does not wait for the sounds.
  SoundSettings.load();
  sounds.load();
  // The audio output is let go in the background, so it costs no battery there. It also closes
  // by itself 20 seconds after the last click.
  AppLifecycleListener(onPause: sounds.release, onDetach: sounds.release);
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final MapEntry(key: family, value: file) in AppFonts.licenses.entries) {
    yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString(file));
  }
}

// flutter build appbundle --flavor play --release
// flutter build apk --flavor github --release
