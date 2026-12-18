// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/data_pack/presentation/data_pack_screen.dart';
import '../../features/display/presentation/animation_screen.dart';
import '../../features/display/presentation/font_size_screen.dart';
import '../../features/dns/presentation/dns_screen.dart';
import '../../features/notification_vault/presentation/notification_vault_screen.dart';
import '../../features/volume/presentation/volume_screen.dart';
import '../../features/home/presentation/main_shell.dart';
import '../../features/screenshot/presentation/screenshot_screen.dart';
import '../../features/payment_qr/presentation/payment_qr_screen.dart';
import '../../features/power/presentation/caffeine_screen.dart';
import '../../features/profiles/data/profile_models.dart';
import '../../features/profiles/presentation/profile_editor_screen.dart';
import '../../features/profiles/presentation/profiles_screen.dart';
import '../../features/quick_texts/presentation/quick_texts_screen.dart';
import '../../features/public_mode/presentation/public_mode_screen.dart';
import '../../features/public_mode/presentation/widgets/public_mode_guard.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/screen_time/presentation/screen_time_screen.dart';

abstract final class AppRouter {
  static const root = '/';
  static const dns = '/dns';
  static const animation = '/animation';
  static const screenshot = '/screenshot';
  static const quickTexts = '/quick-texts';
  static const profiles = '/profiles';
  static const calendar = '/calendar';
  static const paymentQr = '/payment-qr';
  static const fontSize = '/font-size';
  static const caffeine = '/caffeine';
  static const appScreenTime = '/app-screen-time';
  static const publicMode = '/public-mode';
  static const volume = '/volume';
  static const reminders = '/reminders';
  static const notificationVault = '/notification-vault';
  static const dataPack = '/data-pack';

  /// Pass the [Profile] to edit as `arguments`, or nothing to create one.
  static const profileEditor = '/profiles/edit';

  /// Native launch routes (see LaunchRoutes.kt). These are handled by the app, not pushed.
  static const setupLaunch = '/setup';
  static const tileLaunchPrefix = '/tile/';

  /// The config screen for a tile id from a long-press, if it has one.
  static String? routeForTile(String tileId) => switch (tileId) {
        'private_dns' => dns,
        'animation_speed' => animation,
        'screenshot' => screenshot,
        'quick_texts' => quickTexts,
        'profiles' => profiles,
        'bs_date' => calendar,
        'payment_qr' => paymentQr,
        'font_size' => fontSize,
        'caffeine' => caffeine,
        'app_screen_time' => appScreenTime,
        'public_mode' => publicMode,
        'volume' => volume,
        'reminders' => reminders,
        'notification_vault' => notificationVault,
        'data_pack' || 'balance_check' => dataPack,
        _ => null,
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Widget? page = switch (settings.name) {
      root => const MainShell(),
      dns => const DnsScreen(),
      animation => const AnimationScreen(),
      screenshot => const ScreenshotScreen(),
      quickTexts => const PublicModeGuard(tileId: 'quick_texts', child: QuickTextsScreen()),
      profiles => const PublicModeGuard(tileId: 'profiles', child: ProfilesScreen()),
      calendar => const CalendarScreen(),
      paymentQr => const PublicModeGuard(tileId: 'payment_qr', child: PaymentQrScreen()),
      fontSize => const FontSizeScreen(),
      caffeine => const CaffeineScreen(),
      appScreenTime => const AppScreenTimeScreen(),
      publicMode => const PublicModeScreen(),
      volume => const VolumeScreen(),
      reminders => const RemindersScreen(),
      notificationVault =>
        const PublicModeGuard(tileId: 'notification_vault', child: NotificationVaultScreen()),
      dataPack => const DataPackScreen(),
      profileEditor => ProfileEditorScreen(editing: settings.arguments as Profile?),
      _ => null,
    };
    if (page == null) return null;
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
