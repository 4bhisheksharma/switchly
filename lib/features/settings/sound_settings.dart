import 'package:shared_preferences/shared_preferences.dart';

import '../../core/sound/sfx.dart';
import '../../core/storage/pref_keys.dart';

/// Saves whether the app makes its mechanical key, switch and slider sounds. On by default.
abstract final class SoundSettings {
  /// Reads the saved choice, also after a backup is restored.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      Sfx.enabled = prefs.getBool(PrefKeys.uiSounds) ?? true;
    } catch (_) {
      // Keeps the default.
    }
  }

  static Future<void> set(bool enabled) async {
    Sfx.enabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PrefKeys.uiSounds, enabled);
  }
}
