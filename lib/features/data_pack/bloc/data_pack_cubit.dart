import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/data_pack_models.dart';
import '../data/data_pack_repository.dart';

class DataPackState extends Equatable {
  const DataPackState({
    this.loading = true,
    this.hasUsageAccess = false,
    this.config,
    this.status,
    this.measuredBytes = 0,
    this.apps = const [],
    this.hasCallPermission = false,
    this.balanceCode,
    this.savedBalanceCode,
    this.carrier = const CarrierInfo(),
    this.lastBalance,
    this.checkingBalance = false,
  });

  final bool loading;
  final bool hasUsageAccess;
  final DataPackConfig? config;
  final DataPackStatus? status;

  /// What the phone counted this cycle, before the user's correction.
  final int measuredBytes;
  final List<AppDataUsage> apps;

  final bool hasCallPermission;

  /// The code a balance check will send: the saved one or the SIM's preset.
  final String? balanceCode;

  /// Only what the user typed and saved; null when relying on the preset.
  final String? savedBalanceCode;
  final CarrierInfo carrier;
  final BalanceResult? lastBalance;
  final bool checkingBalance;

  bool get hasPack => config != null;
  bool get canCheckBalance => hasCallPermission && isValidUssdCode(balanceCode);

  DataPackState copyWith({
    bool? loading,
    bool? hasUsageAccess,
    DataPackConfig? Function()? config,
    DataPackStatus? Function()? status,
    int? measuredBytes,
    List<AppDataUsage>? apps,
    bool? hasCallPermission,
    String? Function()? balanceCode,
    String? Function()? savedBalanceCode,
    CarrierInfo? carrier,
    BalanceResult? Function()? lastBalance,
    bool? checkingBalance,
  }) {
    return DataPackState(
      loading: loading ?? this.loading,
      hasUsageAccess: hasUsageAccess ?? this.hasUsageAccess,
      config: config != null ? config() : this.config,
      status: status != null ? status() : this.status,
      measuredBytes: measuredBytes ?? this.measuredBytes,
      apps: apps ?? this.apps,
      hasCallPermission: hasCallPermission ?? this.hasCallPermission,
      balanceCode: balanceCode != null ? balanceCode() : this.balanceCode,
      savedBalanceCode: savedBalanceCode != null ? savedBalanceCode() : this.savedBalanceCode,
      carrier: carrier ?? this.carrier,
      lastBalance: lastBalance != null ? lastBalance() : this.lastBalance,
      checkingBalance: checkingBalance ?? this.checkingBalance,
    );
  }

  @override
  List<Object?> get props => [
        loading,
        hasUsageAccess,
        config,
        status,
        measuredBytes,
        apps,
        hasCallPermission,
        balanceCode,
        savedBalanceCode,
        carrier,
        lastBalance,
        checkingBalance,
      ];
}

/// The Data pack screen, Balance check and their tiles.
class DataPackCubit extends Cubit<DataPackState> {
  DataPackCubit(this._repository, {int Function()? clock})
      : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
        super(const DataPackState());

  final DataPackRepository _repository;
  final int Function() _clock;

  /// Reads everything. Safe to call on every resume (permissions change outside the app).
  Future<void> load() async {
    try {
      final config = await _repository.loadConfig();
      final snap = await _repository.snapshot();
      final apps = (snap.hasUsageAccess && config != null) ? await _repository.appUsage() : const <AppDataUsage>[];
      final balance = await _repository.balanceSnapshot();
      final saved = await _repository.loadSavedBalanceCode();
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
        hasUsageAccess: snap.hasUsageAccess,
        config: () => config,
        status: () => snap.status,
        measuredBytes: snap.measuredBytes,
        apps: apps,
        hasCallPermission: balance.hasCallPermission,
        balanceCode: () => balance.code,
        savedBalanceCode: () => saved,
        carrier: balance.carrier,
        lastBalance: () => balance.last,
        checkingBalance: balance.checking || state.checkingBalance,
      ));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(loading: false));
    }
  }

  Future<void> savePack(DataPackConfig config) async {
    await _repository.saveConfig(config);
    await load();
  }

  Future<void> deletePack() async {
    await _repository.saveConfig(null);
    await load();
  }

  /// Starts a new pack of the same size now (the user bought it again).
  Future<void> renew() async {
    final config = state.config;
    if (config == null) return;
    await savePack(config.renewedAt(_clock()));
  }

  /// Makes the pack show [remainingBytes] left, e.g. the figure the operator reports.
  Future<void> correctRemaining(int remainingBytes) async {
    final config = state.config;
    final status = state.status;
    if (config == null) return;
    final corrected = config.correctedTo(
      remainingBytes: remainingBytes,
      measuredBytes: state.measuredBytes,
      cycleStart: status?.cycleStart ?? config.cycleStartAt(_clock()),
    );
    await savePack(corrected);
  }

  Future<void> setAlerts({bool? enabled, int? percent}) async {
    final config = state.config;
    if (config == null) return;
    await savePack(config.copyWith(alertsEnabled: enabled, alertPercent: percent));
  }

  Future<void> openUsageAccess() => _repository.openUsageAccessSettings();

  /// Returns false when the code isn't a valid USSD code.
  Future<bool> saveBalanceCode(String code) async {
    if (!isValidUssdCode(code)) return false;
    await _repository.saveBalanceCode(code.trim());
    await load();
    return true;
  }

  Future<bool> requestCallPermission() async {
    final granted = await _repository.requestCallPermission();
    if (!isClosed) emit(state.copyWith(hasCallPermission: granted));
    return granted;
  }

  Future<BalanceResult?> checkBalance() async {
    if (state.checkingBalance) return null;
    if (!state.hasCallPermission) {
      final granted = await requestCallPermission();
      if (!granted) return null;
    }
    emit(state.copyWith(checkingBalance: true));
    BalanceResult result;
    try {
      result = await _repository.checkBalance(state.balanceCode);
    } catch (_) {
      result = BalanceResult(
        ok: false,
        checkedAt: DateTime.fromMillisecondsSinceEpoch(_clock()),
        error: "Couldn't check the balance. Try again.",
      );
    }
    if (isClosed) return result;
    emit(state.copyWith(checkingBalance: false, lastBalance: () => result));
    return result;
  }

  /// Uses the data figure from the last balance reply as the pack's remaining data.
  Future<void> applyBalanceDataToPack() async {
    final bytes = state.lastBalance?.dataBytes;
    if (bytes == null || state.config == null) return;
    await correctRemaining(bytes);
  }
}
