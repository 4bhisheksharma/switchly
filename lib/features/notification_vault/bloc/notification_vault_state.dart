import 'package:equatable/equatable.dart';

import '../data/notification_vault_models.dart';

final class NotificationVaultState extends Equatable {
  const NotificationVaultState({
    this.loaded = false,
    this.hasAccess = false,
    this.config = const VaultConfig(),
    this.totalCount = 0,
    this.otpCount = 0,
    this.entries = const [],
    this.apps = const [],
    this.searchQuery = '',
    this.selectedPackage,
    this.otpOnly = false,
  });

  final bool loaded;
  final bool hasAccess;
  final VaultConfig config;
  final int totalCount;
  final int otpCount;
  final List<VaultEntry> entries;
  final List<VaultAppSummary> apps;
  final String searchQuery;
  final String? selectedPackage;
  final bool otpOnly;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty || selectedPackage != null || otpOnly;

  NotificationVaultState copyWith({
    bool? loaded,
    bool? hasAccess,
    VaultConfig? config,
    int? totalCount,
    int? otpCount,
    List<VaultEntry>? entries,
    List<VaultAppSummary>? apps,
    String? searchQuery,
    String? Function()? selectedPackage,
    bool? otpOnly,
  }) {
    return NotificationVaultState(
      loaded: loaded ?? this.loaded,
      hasAccess: hasAccess ?? this.hasAccess,
      config: config ?? this.config,
      totalCount: totalCount ?? this.totalCount,
      otpCount: otpCount ?? this.otpCount,
      entries: entries ?? this.entries,
      apps: apps ?? this.apps,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedPackage: selectedPackage != null ? selectedPackage() : this.selectedPackage,
      otpOnly: otpOnly ?? this.otpOnly,
    );
  }

  @override
  List<Object?> get props => [
        loaded,
        hasAccess,
        config,
        totalCount,
        otpCount,
        entries,
        apps,
        searchQuery,
        selectedPackage,
        otpOnly,
      ];
}
