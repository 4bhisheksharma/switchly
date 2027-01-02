/// SharedPreferences keys read by the Kotlin tiles. Keep in sync with `PrefKeys` in
/// android/.../core/SharedConfig.kt.
///
/// Write these with the legacy `SharedPreferences` API: it stores values in the
/// `FlutterSharedPreferences` file (prefixed with `flutter.`) that Kotlin reads. Store
/// anything structured as a JSON string.
abstract final class PrefKeys {
  /// JSON: `{"includeOff", "includeAutomatic", "providers": [{"id", "name", "host", "enabled"}]}`.
  static const dnsConfig = 'dns_config';

  /// JSON: `{"speeds": [double]}` in tap order.
  static const animationConfig = 'animation_config';

  /// JSON array of `{"id", "title", "text"}`.
  static const quickTexts = 'quick_texts';

  /// JSON array of profiles; see lib/features/profiles/data/profile_models.dart.
  static const profiles = 'profiles';

  /// JSON: `{"nepali": bool}`: Devanagari or English for the BS date.
  static const bsConfig = 'bs_config';

  /// JSON array of `{"id", "name", "path"}`; path is an image in the app's files dir.
  static const paymentQrs = 'payment_qrs';

  /// bool: whether to open Payment QR display at maximum brightness. Default true.
  static const paymentQrMaxBrightness = 'payment_qr_max_brightness';

  /// JSON: `{"scales": [double]}` in tap order.
  static const fontConfig = 'font_config';

  /// JSON: `{"minutes": [int], "stopOnLock": bool}`; 0 minutes means no time limit.
  static const caffeineConfig = 'caffeine_config';

  /// bool: show a message at the top after a tile tap (closes the panel). Default false.
  static const showTileMessage = 'show_tile_message';

  /// String: 'dark', 'light', or 'system'. Default 'light'.
  static const appThemeMode = 'app_theme_mode';

  /// bool: whether keys, switches and sliders make their mechanical sounds. Default true.
  static const uiSounds = 'ui_sounds';

  /// JSON: `{"packageName", "appName", "openAppOnTap"}`: selected app for screen time tracking.
  static const appUsageConfig = 'app_usage_config';

  /// JSON: Public mode config (blocked apps, hidden tiles, timeout, protection toggles).
  static const publicModeConfig = 'public_mode_config';

  /// JSON array of reminders; see lib/features/reminders/data/reminder_models.dart.
  static const reminders = 'reminders';

  /// JSON: `{"enabled": bool, "retentionDays": int, "excludedPackages": [String]}`.
  static const notificationVaultConfig = 'notification_vault_config';

  /// JSON: data pack; see lib/features/data_pack/data/data_pack_models.dart (`DataPackConfig`).
  static const dataPackConfig = 'data_pack_config';

  /// JSON: `{"ussdCode": String}`: the operator's balance code, e.g. `*400#`.
  static const balanceCheckConfig = 'balance_check_config';

  /// String: ISO-8601 time after which the GitHub edition may again show its "moving to Google
  /// Play" notice at startup. Absent until the notice has been seen once.
  static const githubSunsetRemindAt = 'github_sunset_remind_at';

  /// String: Google email submitted for Play Closed Testing access, if any.
  static const closedTestingSubmittedEmail = 'closed_testing_submitted_email';

  /// String: ISO-8601 timestamp when Play Closed Testing access was last requested.
  static const closedTestingSubmittedAt = 'closed_testing_submitted_at';
}
