import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../core/platform/qs_channel.dart';

typedef VaultLaunchableApp = ({String package, String label, Uint8List icon});

/// A single dismissed notification stored locally in Android SQLite.
class VaultEntry extends Equatable {
  const VaultEntry({
    required this.id,
    required this.packageName,
    required this.appName,
    required this.title,
    required this.body,
    this.channelName,
    this.otpCode,
    required this.postedAtMillis,
    required this.dismissedAtMillis,
    required this.removalReason,
  });

  final int id;
  final String packageName;
  final String appName;
  final String title;
  final String body;
  final String? channelName;
  final String? otpCode;
  final int postedAtMillis;
  final int dismissedAtMillis;
  final String removalReason;

  DateTime get dismissedAt => DateTime.fromMillisecondsSinceEpoch(dismissedAtMillis);
  DateTime get postedAt => DateTime.fromMillisecondsSinceEpoch(postedAtMillis);

  String get copyableText =>
      [title.trim(), body.trim()].where((s) => s.isNotEmpty).join('\n');

  String get reasonLabel => switch (removalReason) {
        'swiped' => 'Swiped away',
        'cleared_all' => 'Cleared all',
        'tapped' => 'Opened',
        'app_cleared' => 'Cleared by app',
        'timeout' => 'Timed out',
        'snoozed' => 'Snoozed',
        _ => 'Dismissed',
      };

  factory VaultEntry.fromMap(Map<Object?, Object?> map) {
    return VaultEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      channelName: map['channelName'] as String?,
      otpCode: map['otpCode'] as String?,
      postedAtMillis: (map['postedAtMillis'] as num?)?.toInt() ?? 0,
      dismissedAtMillis: (map['dismissedAtMillis'] as num?)?.toInt() ?? 0,
      removalReason: map['removalReason'] as String? ?? 'other',
    );
  }

  @override
  List<Object?> get props => [
        id,
        packageName,
        appName,
        title,
        body,
        channelName,
        otpCode,
        postedAtMillis,
        dismissedAtMillis,
        removalReason,
      ];
}

/// Offline Notification Vault preferences mirrored in `PrefKeys.notificationVaultConfig`.
class VaultConfig extends Equatable {
  const VaultConfig({
    this.enabled = true,
    this.retentionDays = 7,
    this.excludedPackages = const [],
  });

  final bool enabled;
  final int retentionDays;
  final List<String> excludedPackages;

  VaultConfig copyWith({
    bool? enabled,
    int? retentionDays,
    List<String>? excludedPackages,
  }) =>
      VaultConfig(
        enabled: enabled ?? this.enabled,
        retentionDays: retentionDays ?? this.retentionDays,
        excludedPackages: excludedPackages ?? this.excludedPackages,
      );

  factory VaultConfig.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const VaultConfig();
    final rawExcluded = map['excludedPackages'] as List<Object?>? ?? const [];
    return VaultConfig(
      enabled: map['enabled'] as bool? ?? true,
      retentionDays: ((map['retentionDays'] as num?)?.toInt() ?? 7).clamp(1, 30),
      excludedPackages: rawExcluded.whereType<String>().toList(),
    );
  }

  @override
  List<Object?> get props => [enabled, retentionDays, excludedPackages];
}

/// Captured notification count grouped by app package name.
class VaultAppSummary extends Equatable {
  const VaultAppSummary({
    required this.packageName,
    required this.appName,
    required this.count,
  });

  final String packageName;
  final String appName;
  final int count;

  factory VaultAppSummary.fromMap(Map<Object?, Object?> map) {
    return VaultAppSummary(
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      count: (map['count'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [packageName, appName, count];
}

class VaultSnapshot extends Equatable {
  const VaultSnapshot({
    this.hasAccess = false,
    this.config = const VaultConfig(),
    this.totalCount = 0,
    this.otpCount = 0,
    this.entries = const [],
    this.apps = const [],
  });

  final bool hasAccess;
  final VaultConfig config;
  final int totalCount;
  final int otpCount;
  final List<VaultEntry> entries;
  final List<VaultAppSummary> apps;

  @override
  List<Object?> get props => [hasAccess, config, totalCount, otpCount, entries, apps];
}

class NotificationVaultRepository {
  NotificationVaultRepository(this._channel);

  final QsChannel _channel;

  Stream<void> get onVaultChanged => _channel.onNotificationVaultChanged;

  Future<bool> hasAccess() async {
    try {
      return await _channel.hasNotificationVaultAccess();
    } catch (_) {
      return false;
    }
  }

  Future<bool> openAccessSettings() async {
    try {
      return await _channel.openNotificationVaultSettings();
    } catch (_) {
      return false;
    }
  }

  Future<VaultSnapshot> fetchSnapshot({
    String? query,
    String? packageName,
    bool otpOnly = false,
    int limit = 150,
    int offset = 0,
  }) async {
    try {
      final map = await _channel.getNotificationVaultSnapshot(
        query: query,
        packageName: packageName,
        otpOnly: otpOnly,
        limit: limit,
        offset: offset,
      );
      if (map.isEmpty) {
        return VaultSnapshot(hasAccess: await hasAccess());
      }
      final rawEntries = map['entries'] as List<Object?>? ?? const [];
      final rawApps = map['apps'] as List<Object?>? ?? const [];
      final rawConfig = map['config'] as Map<Object?, Object?>?;
      return VaultSnapshot(
        hasAccess: map['hasAccess'] as bool? ?? false,
        config: VaultConfig.fromMap(rawConfig),
        totalCount: (map['totalCount'] as num?)?.toInt() ?? 0,
        otpCount: (map['otpCount'] as num?)?.toInt() ?? 0,
        entries: rawEntries
            .whereType<Map<Object?, Object?>>()
            .map(VaultEntry.fromMap)
            .toList(),
        apps: rawApps
            .whereType<Map<Object?, Object?>>()
            .map(VaultAppSummary.fromMap)
            .toList(),
      );
    } catch (_) {
      return const VaultSnapshot();
    }
  }

  Future<bool> deleteEntry(int id) async {
    try {
      return await _channel.deleteNotificationVaultEntry(id);
    } catch (_) {
      return false;
    }
  }

  Future<bool> clearAll() async {
    try {
      return await _channel.clearNotificationVault();
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveConfig(VaultConfig config) async {
    try {
      return await _channel.saveNotificationVaultConfig(
        enabled: config.enabled,
        retentionDays: config.retentionDays,
        excludedPackages: config.excludedPackages,
      );
    } catch (_) {
      return false;
    }
  }

  Future<List<VaultLaunchableApp>> getLaunchableApps() async {
    try {
      return await _channel.getLaunchableApps();
    } catch (_) {
      return const [];
    }
  }
}
