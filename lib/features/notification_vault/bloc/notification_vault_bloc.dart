import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/notification_vault_models.dart';
import 'notification_vault_event.dart';
import 'notification_vault_state.dart';

export 'notification_vault_event.dart';
export 'notification_vault_state.dart';

class NotificationVaultBloc extends Bloc<NotificationVaultEvent, NotificationVaultState> {
  NotificationVaultBloc(this._repository) : super(const NotificationVaultState()) {
    on<NotificationVaultStarted>(_onStarted);
    on<NotificationVaultRefreshed>(_onRefreshed);
    on<NotificationVaultSearchChanged>(_onSearchChanged);
    on<NotificationVaultAppFilterChanged>(_onAppFilterChanged);
    on<NotificationVaultOtpOnlyToggled>(_onOtpOnlyToggled);
    on<NotificationVaultCaptureToggled>(_onCaptureToggled);
    on<NotificationVaultRetentionChanged>(_onRetentionChanged);
    on<NotificationVaultExcludedAppsSaved>(_onExcludedAppsSaved);
    on<NotificationVaultEntryDeleted>(_onEntryDeleted);
    on<NotificationVaultCleared>(_onCleared);

    _sub = _repository.onVaultChanged.listen((_) {
      add(const NotificationVaultRefreshed());
    });
  }

  final NotificationVaultRepository _repository;
  StreamSubscription<void>? _sub;
  int _reloadEpoch = 0;

  Future<void> _onStarted(
    NotificationVaultStarted event,
    Emitter<NotificationVaultState> emit,
  ) =>
      _reload(emit);

  Future<void> _onRefreshed(
    NotificationVaultRefreshed event,
    Emitter<NotificationVaultState> emit,
  ) =>
      _reload(emit);

  Future<void> _onSearchChanged(
    NotificationVaultSearchChanged event,
    Emitter<NotificationVaultState> emit,
  ) {
    final nextQuery = event.query;
    return _reload(
      emit,
      query: nextQuery,
      selectedPackage: state.selectedPackage,
      otpOnly: state.otpOnly,
      beforeFetch: state.copyWith(searchQuery: nextQuery),
    );
  }

  Future<void> _onAppFilterChanged(
    NotificationVaultAppFilterChanged event,
    Emitter<NotificationVaultState> emit,
  ) {
    final nextPkg = event.packageName;
    return _reload(
      emit,
      query: state.searchQuery,
      selectedPackage: nextPkg,
      otpOnly: state.otpOnly,
      beforeFetch: state.copyWith(selectedPackage: () => nextPkg),
    );
  }

  Future<void> _onOtpOnlyToggled(
    NotificationVaultOtpOnlyToggled event,
    Emitter<NotificationVaultState> emit,
  ) {
    return _reload(
      emit,
      query: state.searchQuery,
      selectedPackage: state.selectedPackage,
      otpOnly: event.otpOnly,
      beforeFetch: state.copyWith(otpOnly: event.otpOnly),
    );
  }

  Future<void> _onCaptureToggled(
    NotificationVaultCaptureToggled event,
    Emitter<NotificationVaultState> emit,
  ) async {
    final updated = state.config.copyWith(enabled: event.enabled);
    emit(state.copyWith(config: updated));
    await _repository.saveConfig(updated);
    await _reload(emit);
  }

  Future<void> _onRetentionChanged(
    NotificationVaultRetentionChanged event,
    Emitter<NotificationVaultState> emit,
  ) async {
    final updated = state.config.copyWith(retentionDays: event.retentionDays);
    emit(state.copyWith(config: updated));
    await _repository.saveConfig(updated);
    await _reload(emit);
  }

  Future<void> _onExcludedAppsSaved(
    NotificationVaultExcludedAppsSaved event,
    Emitter<NotificationVaultState> emit,
  ) async {
    final updated = state.config.copyWith(excludedPackages: event.excludedPackages);
    emit(state.copyWith(config: updated));
    await _repository.saveConfig(updated);
    await _reload(emit);
  }

  Future<void> _onEntryDeleted(
    NotificationVaultEntryDeleted event,
    Emitter<NotificationVaultState> emit,
  ) async {
    await _repository.deleteEntry(event.id);
    await _reload(emit);
  }

  Future<void> _onCleared(
    NotificationVaultCleared event,
    Emitter<NotificationVaultState> emit,
  ) async {
    await _repository.clearAll();
    await _reload(
      emit,
      query: state.searchQuery,
      selectedPackage: null,
      otpOnly: false,
      beforeFetch: state.copyWith(selectedPackage: () => null, otpOnly: false),
    );
  }

  Future<void> _reload(
    Emitter<NotificationVaultState> emit, {
    String? query,
    String? selectedPackage,
    bool? otpOnly,
    NotificationVaultState? beforeFetch,
  }) async {
    final myEpoch = ++_reloadEpoch;
    final baseState = beforeFetch ?? state;
    if (beforeFetch != null) {
      emit(beforeFetch);
    }
    final effectiveQuery = query ?? baseState.searchQuery;
    final effectivePkg =
        beforeFetch != null ? baseState.selectedPackage : (selectedPackage ?? baseState.selectedPackage);
    final effectiveOtpOnly = otpOnly ?? baseState.otpOnly;

    final snapshot = await _repository.fetchSnapshot(
      query: effectiveQuery.trim().isEmpty ? null : effectiveQuery.trim(),
      packageName: effectivePkg,
      otpOnly: effectiveOtpOnly,
    );
    if (myEpoch != _reloadEpoch) return;

    final pkgStillExists = effectivePkg == null ||
        snapshot.apps.any((a) => a.packageName == effectivePkg);

    if (effectivePkg != null && !pkgStillExists) {
      final refreshed = await _repository.fetchSnapshot(
        query: effectiveQuery.trim().isEmpty ? null : effectiveQuery.trim(),
        packageName: null,
        otpOnly: effectiveOtpOnly,
      );
      if (myEpoch != _reloadEpoch) return;
      emit(
        baseState.copyWith(
          loaded: true,
          hasAccess: refreshed.hasAccess,
          config: refreshed.config,
          totalCount: refreshed.totalCount,
          otpCount: refreshed.otpCount,
          entries: refreshed.entries,
          apps: refreshed.apps,
          selectedPackage: () => null,
        ),
      );
      return;
    }

    emit(
      baseState.copyWith(
        loaded: true,
        hasAccess: snapshot.hasAccess,
        config: snapshot.config,
        totalCount: snapshot.totalCount,
        otpCount: snapshot.otpCount,
        entries: snapshot.entries,
        apps: snapshot.apps,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
