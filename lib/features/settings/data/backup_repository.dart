import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/platform/qs_channel.dart';

/// Result returned by [BackupRepository.exportBackup] or [BackupRepository.importBackup].
class BackupTransferResult {
  const BackupTransferResult({
    required this.cancelled,
    required this.prefsCount,
    required this.quickTextsCount,
    required this.paymentQrCount,
    required this.remindersCount,
    required this.profilesCount,
  });

  final bool cancelled;
  final int prefsCount;
  final int quickTextsCount;
  final int paymentQrCount;
  final int remindersCount;
  final int profilesCount;

  factory BackupTransferResult.fromPlatformResult(BackupOutcome outcome) =>
      BackupTransferResult(
        cancelled: outcome.cancelled,
        prefsCount: outcome.prefsCount,
        quickTextsCount: outcome.quickTextsCount,
        paymentQrCount: outcome.paymentQrCount,
        remindersCount: outcome.remindersCount,
        profilesCount: outcome.profilesCount,
      );

  /// Human-readable count summary for snackbar confirmation messages.
  String formatSummary() {
    final parts = <String>[];
    if (paymentQrCount > 0) {
      parts.add('$paymentQrCount ${paymentQrCount == 1 ? 'QR' : 'QRs'}');
    }
    if (quickTextsCount > 0) {
      parts.add('$quickTextsCount quick ${quickTextsCount == 1 ? 'text' : 'texts'}');
    }
    if (remindersCount > 0) {
      parts.add('$remindersCount ${remindersCount == 1 ? 'reminder' : 'reminders'}');
    }
    if (profilesCount > 0) {
      parts.add('$profilesCount ${profilesCount == 1 ? 'profile' : 'profiles'}');
    }
    if (parts.isEmpty) {
      return '$prefsCount ${prefsCount == 1 ? 'setting' : 'settings'}';
    }
    return parts.join(', ');
  }
}

/// Coordinates Android SAF ZIP backup export and atomic restore with Dart preference reloading.
class BackupRepository {
  const BackupRepository(this.channel);

  final QsChannel channel;

  Future<BackupTransferResult> exportBackup() async {
    final outcome = await channel.exportBackup();
    return BackupTransferResult.fromPlatformResult(outcome);
  }

  Future<BackupTransferResult> importBackup() async {
    final outcome = await channel.importBackup();
    if (!outcome.cancelled) {
      // Flush SharedPreferences' in-memory Dart cache so BLoCs read restored values immediately.
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
    }
    return BackupTransferResult.fromPlatformResult(outcome);
  }
}
