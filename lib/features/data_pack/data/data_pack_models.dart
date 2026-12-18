import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

const int kKB = 1000;
const int kMB = 1000 * 1000;
const int kGB = 1000 * 1000 * 1000;
const int kDayMs = 24 * 60 * 60 * 1000;

/// "1.2 GB", "850 MB", "12 KB", "0 MB". Decimal units, as operators advertise packs.
/// Matches `DataPackMath.formatBytes` in Kotlin so the app and tile agree.
String formatDataBytes(int bytes) {
  final b = bytes < 0 ? 0 : bytes;
  if (b >= kGB) {
    final gb = b / kGB;
    if (gb >= 10) return '${gb.toStringAsFixed(0)} GB';
    final s = gb.toStringAsFixed(1);
    return '${s.endsWith('.0') ? s.substring(0, s.length - 2) : s} GB';
  }
  if (b >= kMB) return '${(b / kMB).toStringAsFixed(0)} MB';
  if (b > 0) return '${(b / kKB < 1 ? 1 : b / kKB).toStringAsFixed(0)} KB';
  return '0 MB';
}

/// Parses "1.5", "1,024", "500" into a positive number, or null.
double? parseAmount(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', ''));
  if (value == null || value.isNaN || value <= 0) return null;
  return value;
}

/// True for codes Android can send as USSD (`*400#`, `*17123*1#`). Mirrors Kotlin.
bool isValidUssdCode(String? code) {
  final c = code?.trim() ?? '';
  return c.length >= 3 && c.length <= 40 && RegExp(r'^[*#][0-9*#]*#$').hasMatch(c);
}

/// A mobile data pack, saved as JSON under `PrefKeys.dataPackConfig` and read by Kotlin.
class DataPackConfig extends Equatable {
  const DataPackConfig({
    this.name = '',
    required this.totalBytes,
    required this.startedAt,
    required this.validityDays,
    this.autoRenew = false,
    this.alertsEnabled = true,
    this.alertPercent = 80,
    this.adjustmentBytes = 0,
    this.adjustmentCycleStart = 0,
  });

  final String name;
  final int totalBytes;

  /// Epoch millis when the pack (or its first cycle, with [autoRenew]) started.
  final int startedAt;
  final int validityDays;

  /// Repeats every [validityDays] from [startedAt], for packs that renew automatically.
  final bool autoRenew;
  final bool alertsEnabled;
  final int alertPercent;

  /// Correction so the phone's count matches the operator's; only for the cycle that
  /// started at [adjustmentCycleStart].
  final int adjustmentBytes;
  final int adjustmentCycleStart;

  bool get isValid => totalBytes > 0 && validityDays > 0 && startedAt > 0;

  String get displayName => name.trim().isEmpty ? 'Data pack' : name.trim();

  /// Start of the cycle that contains [now]. Mirrors `DataPackMath.cycleStart`.
  int cycleStartAt(int now) {
    if (!autoRenew || now <= startedAt) return startedAt;
    final period = validityDays * kDayMs;
    return startedAt + ((now - startedAt) ~/ period) * period;
  }

  /// A copy that shows [remainingBytes] left now, given [measuredBytes] counted by the phone
  /// this cycle. Mirrors `DataPackMath.adjustmentFor`.
  DataPackConfig correctedTo({
    required int remainingBytes,
    required int measuredBytes,
    required int cycleStart,
  }) {
    final targetUsed = (totalBytes - remainingBytes).clamp(0, totalBytes);
    return copyWith(
      adjustmentBytes: targetUsed - (measuredBytes < 0 ? 0 : measuredBytes),
      adjustmentCycleStart: cycleStart,
    );
  }

  /// Starts a fresh pack of the same size and validity at [now], dropping any correction.
  DataPackConfig renewedAt(int now) =>
      copyWith(startedAt: now, adjustmentBytes: 0, adjustmentCycleStart: 0);

  DataPackConfig copyWith({
    String? name,
    int? totalBytes,
    int? startedAt,
    int? validityDays,
    bool? autoRenew,
    bool? alertsEnabled,
    int? alertPercent,
    int? adjustmentBytes,
    int? adjustmentCycleStart,
  }) {
    return DataPackConfig(
      name: name ?? this.name,
      totalBytes: totalBytes ?? this.totalBytes,
      startedAt: startedAt ?? this.startedAt,
      validityDays: validityDays ?? this.validityDays,
      autoRenew: autoRenew ?? this.autoRenew,
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      alertPercent: alertPercent ?? this.alertPercent,
      adjustmentBytes: adjustmentBytes ?? this.adjustmentBytes,
      adjustmentCycleStart: adjustmentCycleStart ?? this.adjustmentCycleStart,
    );
  }

  Map<String, Object> toMap() => {
        'name': name,
        'totalBytes': totalBytes,
        'startedAt': startedAt,
        'validityDays': validityDays,
        'autoRenew': autoRenew,
        'alertsEnabled': alertsEnabled,
        'alertPercent': alertPercent,
        'adjustmentBytes': adjustmentBytes,
        'adjustmentCycleStart': adjustmentCycleStart,
      };

  String toJson() => jsonEncode(toMap());

  /// Null for missing, malformed or unusable JSON.
  static DataPackConfig? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      int i(String k, int d) => (m[k] as num?)?.toInt() ?? d;
      final config = DataPackConfig(
        name: (m['name'] as String?) ?? '',
        totalBytes: i('totalBytes', 0),
        startedAt: i('startedAt', 0),
        validityDays: i('validityDays', 0),
        autoRenew: (m['autoRenew'] as bool?) ?? false,
        alertsEnabled: (m['alertsEnabled'] as bool?) ?? true,
        alertPercent: i('alertPercent', 80).clamp(1, 99),
        adjustmentBytes: i('adjustmentBytes', 0),
        adjustmentCycleStart: i('adjustmentCycleStart', 0),
      );
      return config.isValid ? config : null;
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [
        name,
        totalBytes,
        startedAt,
        validityDays,
        autoRenew,
        alertsEnabled,
        alertPercent,
        adjustmentBytes,
        adjustmentCycleStart,
      ];
}

/// Where the pack stands, as calculated natively (`DataPack.statusMap`).
class DataPackStatus extends Equatable {
  const DataPackStatus({
    required this.cycleStart,
    required this.expiresAt,
    required this.usedBytes,
    required this.remainingBytes,
    required this.totalBytes,
    required this.percentUsed,
    required this.expired,
    required this.daysLeft,
    required this.dailyBudgetBytes,
  });

  final int cycleStart;
  final int expiresAt;
  final int usedBytes;
  final int remainingBytes;
  final int totalBytes;
  final int percentUsed;
  final bool expired;
  final int daysLeft;
  final int dailyBudgetBytes;

  bool get usedUp => remainingBytes <= 0;

  /// 0.0–1.0 for a progress bar.
  double get fractionUsed => totalBytes <= 0 ? 0 : (usedBytes / totalBytes).clamp(0.0, 1.0);

  factory DataPackStatus.fromMap(Map<Object?, Object?> m) {
    int i(String k) => (m[k] as num?)?.toInt() ?? 0;
    return DataPackStatus(
      cycleStart: i('cycleStart'),
      expiresAt: i('expiresAt'),
      usedBytes: i('usedBytes'),
      remainingBytes: i('remainingBytes'),
      totalBytes: i('totalBytes'),
      percentUsed: i('percentUsed'),
      expired: (m['expired'] as bool?) ?? false,
      daysLeft: i('daysLeft'),
      dailyBudgetBytes: i('dailyBudgetBytes'),
    );
  }

  @override
  List<Object?> get props => [
        cycleStart,
        expiresAt,
        usedBytes,
        remainingBytes,
        totalBytes,
        percentUsed,
        expired,
        daysLeft,
        dailyBudgetBytes,
      ];
}

/// Native snapshot: permission, whether a pack is saved, and its status.
class DataPackSnapshot {
  const DataPackSnapshot({
    required this.hasUsageAccess,
    required this.configured,
    this.status,
    this.measuredBytes = 0,
  });

  final bool hasUsageAccess;
  final bool configured;
  final DataPackStatus? status;

  /// What the phone counted this cycle, before the user's correction.
  final int measuredBytes;

  factory DataPackSnapshot.fromMap(Map<Object?, Object?> m) {
    final status = m['status'];
    return DataPackSnapshot(
      hasUsageAccess: (m['hasUsageAccess'] as bool?) ?? false,
      configured: (m['configured'] as bool?) ?? false,
      status: status is Map ? DataPackStatus.fromMap(status) : null,
      measuredBytes: (m['measuredBytes'] as num?)?.toInt() ?? 0,
    );
  }
}

class AppDataUsage extends Equatable {
  const AppDataUsage({required this.label, required this.bytes, this.packageName, this.icon});

  final String label;
  final int bytes;
  final String? packageName;
  final Uint8List? icon;

  factory AppDataUsage.fromMap(Map<Object?, Object?> m) => AppDataUsage(
        label: (m['label'] as String?) ?? 'Unknown',
        bytes: (m['bytes'] as num?)?.toInt() ?? 0,
        packageName: m['package'] as String?,
        icon: m['icon'] as Uint8List?,
      );

  @override
  List<Object?> get props => [label, bytes, packageName];
}

/// The SIM's operator and Switchly's suggested balance code for it.
class CarrierInfo extends Equatable {
  const CarrierInfo({
    this.simName,
    this.presetName,
    this.presetCode,
    this.hasSim = false,
    this.hasTelephony = true,
  });

  final String? simName;
  final String? presetName;
  final String? presetCode;
  final bool hasSim;
  final bool hasTelephony;

  factory CarrierInfo.fromMap(Map<Object?, Object?>? m) {
    if (m == null) return const CarrierInfo();
    return CarrierInfo(
      simName: m['simName'] as String?,
      presetName: m['presetName'] as String?,
      presetCode: m['presetCode'] as String?,
      hasSim: (m['hasSim'] as bool?) ?? false,
      hasTelephony: (m['hasTelephony'] as bool?) ?? true,
    );
  }

  @override
  List<Object?> get props => [simName, presetName, presetCode, hasSim, hasTelephony];
}

/// A balance check reply (or failure), parsed natively by `UssdParser`.
class BalanceResult extends Equatable {
  const BalanceResult({
    required this.ok,
    required this.checkedAt,
    this.raw = '',
    this.balance,
    this.data,
    this.dataBytes,
    this.validity,
    this.summary,
    this.error,
  });

  final bool ok;
  final DateTime checkedAt;
  final String raw;
  final String? balance;
  final String? data;
  final int? dataBytes;
  final String? validity;
  final String? summary;
  final String? error;

  factory BalanceResult.fromMap(Map<Object?, Object?> m) => BalanceResult(
        ok: (m['ok'] as bool?) ?? false,
        checkedAt: DateTime.fromMillisecondsSinceEpoch((m['checkedAt'] as num?)?.toInt() ?? 0),
        raw: (m['raw'] as String?) ?? '',
        balance: m['balance'] as String?,
        data: m['data'] as String?,
        dataBytes: (m['dataBytes'] as num?)?.toInt(),
        validity: m['validity'] as String?,
        summary: m['summary'] as String?,
        error: m['error'] as String?,
      );

  @override
  List<Object?> get props => [ok, checkedAt, raw, balance, data, dataBytes, validity, summary, error];
}

class BalanceSnapshot {
  const BalanceSnapshot({
    required this.hasCallPermission,
    this.code,
    this.checking = false,
    this.carrier = const CarrierInfo(),
    this.last,
    this.lastGood,
  });

  final bool hasCallPermission;
  final String? code;
  final bool checking;
  final CarrierInfo carrier;
  final BalanceResult? last;

  /// The latest successful check; still shown when a later one fails.
  final BalanceResult? lastGood;

  factory BalanceSnapshot.fromMap(Map<Object?, Object?> m) {
    final last = m['last'];
    final good = m['lastGood'];
    return BalanceSnapshot(
      hasCallPermission: (m['hasCallPermission'] as bool?) ?? false,
      code: m['code'] as String?,
      checking: (m['checking'] as bool?) ?? false,
      carrier: CarrierInfo.fromMap(m['carrier'] as Map<Object?, Object?>?),
      last: last is Map ? BalanceResult.fromMap(last) : null,
      lastGood: good is Map ? BalanceResult.fromMap(good) : null,
    );
  }
}
