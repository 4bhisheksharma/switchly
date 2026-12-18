import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/platform/qs_channel.dart';
import '../../../core/storage/pref_keys.dart';
import 'data_pack_models.dart';

/// Saves the pack and balance code (read by the Kotlin tiles), and reads usage natively.
class DataPackRepository {
  const DataPackRepository(this._channel);

  final QsChannel _channel;

  Future<DataPackConfig?> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return DataPackConfig.tryParse(prefs.getString(PrefKeys.dataPackConfig));
  }

  /// Saves (or with null, removes) the pack, then updates alerts and tiles.
  Future<void> saveConfig(DataPackConfig? config) async {
    final prefs = await SharedPreferences.getInstance();
    if (config == null) {
      await prefs.remove(PrefKeys.dataPackConfig);
    } else {
      await prefs.setString(PrefKeys.dataPackConfig, config.toJson());
    }
    await _channel.syncDataPack();
  }

  Future<DataPackSnapshot> snapshot() async => DataPackSnapshot.fromMap(await _channel.getDataPackState());

  Future<List<AppDataUsage>> appUsage() async =>
      (await _channel.getDataPackApps()).map(AppDataUsage.fromMap).toList();

  Future<bool> openUsageAccessSettings() => _channel.openUsageAccessSettings();

  Future<BalanceSnapshot> balanceSnapshot() async => BalanceSnapshot.fromMap(await _channel.getBalanceState());

  /// The code the user saved, or null (the native side then falls back to the SIM preset).
  Future<String?> loadSavedBalanceCode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(PrefKeys.balanceCheckConfig);
    if (raw == null) return null;
    try {
      final code = (jsonDecode(raw) as Map<String, dynamic>)['ussdCode'] as String?;
      return (code == null || code.trim().isEmpty) ? null : code.trim();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBalanceCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PrefKeys.balanceCheckConfig, jsonEncode({'ussdCode': code.trim()}));
    await _channel.syncDataPack();
  }

  Future<BalanceResult> checkBalance([String? code]) async =>
      BalanceResult.fromMap(await _channel.checkBalance(code));

  Future<bool> notificationsAllowed() async =>
      (await _channel.getReminderPermissions()).notificationsAllowed;

  Future<bool> requestNotificationPermission() => _channel.requestNotificationPermission();

  Future<bool> requestCallPermission() => _channel.requestCallPermission();
}
