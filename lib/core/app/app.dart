import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_update/in_app_update.dart' as play_update;

import '../platform/qs_channel.dart';
import '../sound/sfx.dart';
import '../ui/paper/paper_grain_overlay.dart';
import '../../features/closed_testing/cubit/closed_testing_cubit.dart';
import '../../features/closed_testing/data/closed_testing_repository.dart';
import '../../features/data_pack/bloc/data_pack_cubit.dart';
import '../../features/data_pack/data/data_pack_repository.dart';
import '../../features/display/bloc/display_bloc.dart';
import '../../features/display/data/display_repository.dart';
import '../../features/calendar/data/bs_format.dart';
import '../../features/dns/bloc/dns_bloc.dart';
import '../../features/feedback/data/email_submission_service.dart';
import '../../features/network/bloc/network_bloc.dart';
import '../../features/network/data/network_repository.dart';
import '../../features/notification_vault/bloc/notification_vault_bloc.dart';
import '../../features/notification_vault/data/notification_vault_models.dart';
import '../../features/payment_qr/bloc/payment_qr_bloc.dart';
import '../../features/payment_qr/data/payment_qr.dart';
import '../../features/power/bloc/power_cubits.dart';
import '../../features/power/data/power_models.dart';
import '../../features/profiles/bloc/profiles_bloc.dart';
import '../../features/profiles/data/profile_models.dart';
import '../../features/quick_texts/bloc/quick_texts_bloc.dart';
import '../../features/quick_texts/data/quick_text.dart';
import '../../features/dns/data/dns_repository.dart';
import '../../features/setup/bloc/setup_bloc.dart';
import '../../features/setup/data/setup_repository.dart';
import '../../features/settings/data/backup_repository.dart';
import '../../features/settings/theme_cubit.dart';
import '../../features/settings/tile_message_cubit.dart';
import '../../features/setup/presentation/permission_sheet.dart';
import '../../features/updater/cubit/update_cubit.dart';
import '../../features/updater/data/update_repository.dart';
import '../../features/public_mode/bloc/public_mode_bloc.dart';
import '../../features/public_mode/data/public_mode_models.dart';
import '../../features/reminders/bloc/reminders_bloc.dart';
import '../../features/reminders/data/reminder_models.dart';
import '../../features/screen_time/bloc/screen_time_bloc.dart';
import '../../features/screen_time/data/screen_time_repository.dart';
import '../../features/volume/bloc/volume_bloc.dart';
import '../../features/volume/data/volume_models.dart';
import '../../features/volume/data/volume_repository.dart';
import 'router.dart';
import 'theme.dart';

class SwitchlyApp extends StatefulWidget {
  const SwitchlyApp({super.key, required this.channel});

  final QsChannel channel;

  @override
  State<SwitchlyApp> createState() => _SwitchlyAppState();
}

class _SwitchlyAppState extends State<SwitchlyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final SetupRepository _setupRepository = SetupRepository(widget.channel);
  late final SetupBloc _setupBloc = SetupBloc(_setupRepository)
    ..add(const SetupStarted());
  late final DnsBloc _dnsBloc = DnsBloc(DnsRepository(widget.channel))
    ..add(const DnsStarted());
  late final DisplayBloc _displayBloc = DisplayBloc(DisplayRepository(widget.channel))
    ..add(const DisplayStarted());
  late final NetworkBloc _networkBloc = NetworkBloc(NetworkRepository(widget.channel))
    ..add(const NetworkStarted());
  late final QuickTextsBloc _quickTextsBloc = QuickTextsBloc(const QuickTextsRepository())
    ..add(const QuickTextsStarted());
  late final ProfilesBloc _profilesBloc = ProfilesBloc(ProfilesRepository(widget.channel))
    ..add(const ProfilesStarted());
  late final PaymentQrBloc _paymentQrBloc = PaymentQrBloc(const PaymentQrRepository())
    ..add(const PaymentQrsStarted());
  late final PowerRepository _powerRepository = PowerRepository(widget.channel);
  late final CaffeineCubit _caffeineCubit = CaffeineCubit(_powerRepository)..load();
  late final BatteryCubit _batteryCubit = BatteryCubit(_powerRepository)..resume();
  late final UpdateRepository _updateRepository = UpdateRepository(channel: widget.channel);
  late final UpdateCubit _updateCubit = UpdateCubit(repository: _updateRepository);
  late final EmailSubmissionService _emailSubmissionService =
      EmailSubmissionService(channel: widget.channel);
  late final ClosedTestingRepository _closedTestingRepository = ClosedTestingRepository(
    channel: widget.channel,
    emailService: _emailSubmissionService,
  );
  late final ClosedTestingCubit _closedTestingCubit =
      ClosedTestingCubit(_closedTestingRepository)..load();
  late final ScreenTimeRepository _screenTimeRepository = ScreenTimeRepository(widget.channel);
  late final ScreenTimeBloc _screenTimeBloc = ScreenTimeBloc(_screenTimeRepository)..add(const ScreenTimeStarted());
  late final PublicModeRepository _publicModeRepository = PublicModeRepository(widget.channel);
  late final PublicModeBloc _publicModeBloc = PublicModeBloc(_publicModeRepository)..add(const PublicModeStarted());
  late final VolumeRepository _volumeRepository = VolumeRepository(channel: widget.channel);
  late final VolumeBloc _volumeBloc = VolumeBloc(_volumeRepository)..add(const VolumeStarted());
  late final RemindersRepository _remindersRepository = RemindersRepository(channel: widget.channel);
  late final RemindersBloc _remindersBloc = RemindersBloc(_remindersRepository)..add(const RemindersStarted());
  late final NotificationVaultRepository _notificationVaultRepository =
      NotificationVaultRepository(widget.channel);
  late final NotificationVaultBloc _notificationVaultBloc =
      NotificationVaultBloc(_notificationVaultRepository)
        ..add(const NotificationVaultStarted());
  late final DataPackCubit _dataPackCubit = DataPackCubit(DataPackRepository(widget.channel))..load();
  late final BackupRepository _backupRepository = BackupRepository(widget.channel);
  late final BsScriptCubit _bsScriptCubit = BsScriptCubit(widget.channel);
  final TileMessageCubit _tileMessageCubit = TileMessageCubit();
  final ThemeCubit _themeCubit = ThemeCubit();
  final ThemeData _lightTheme = AppTheme.light();
  final ThemeData _darkTheme = AppTheme.dark();
  late final StreamSubscription<String> _launchSub;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    if (appFlavor == 'play') {
      _checkPlayStoreUpdate();
    } else {
      _updateCubit.checkForUpdate();
    }
    _launchSub = widget.channel.launchRoutes.listen(_handleLaunchRoute);
    // Permission grants and tile taps happen outside the app, so re-read on every return.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _setupBloc.add(const SetupPermissionCheckRequested());
        _dnsBloc.add(const DnsLiveStateRefreshed());
        _displayBloc.add(const DisplayRefreshed());
        _networkBloc.add(const NetworkRefreshed());
        _profilesBloc.add(const ProfilesRefreshed());
        _caffeineCubit.refresh();
        _batteryCubit.resume();
        if (appFlavor == 'play') {
          play_update.InAppUpdate.completeFlexibleUpdate().catchError((_) {});
        } else {
          _updateCubit.checkInstallPermission();
          if (_updateCubit.state is UpdateOffline) {
            _updateCubit.checkForUpdate();
          }
        }
        _screenTimeBloc.add(const ScreenTimePermissionCheckRequested());
        _screenTimeBloc.add(const ScreenTimeRefreshed());
        _publicModeBloc.add(const PublicModeRefreshed());
        _publicModeBloc.add(const PublicModePermissionsChecked());
        _volumeBloc.add(const VolumeRefreshed());
        _remindersBloc.add(const RemindersRefreshed());
        _notificationVaultBloc.add(const NotificationVaultRefreshed());
        _dataPackCubit.load();
      },
      onPause: () => _batteryCubit.pause(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final route = await widget.channel.takeLaunchRoute();
      if (route != null) _handleLaunchRoute(route);
    });
  }

  Future<void> _checkPlayStoreUpdate() async {
    try {
      final info = await play_update.InAppUpdate.checkForUpdate();
      if (info.updateAvailability == play_update.UpdateAvailability.updateAvailable) {
        if (info.flexibleUpdateAllowed) {
          await play_update.InAppUpdate.startFlexibleUpdate();
          await play_update.InAppUpdate.completeFlexibleUpdate();
        } else if (info.immediateUpdateAllowed) {
          await play_update.InAppUpdate.performImmediateUpdate();
        }
      }
    } catch (_) {
      // Normal when sideloaded / developing locally / offline
    }
  }

  /// Handles a tile tap (`/setup`) or long-press (`/tile/<id>`) that opened the app.
  void _handleLaunchRoute(String route) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    // Also closes any open sheet, so the target always ends up on top.
    navigator.popUntil((r) => r.isFirst);
    if (route == AppRouter.setupLaunch) {
      _setupBloc.add(const SetupPermissionCheckRequested());
      showPermissionSheet(navigator.overlay!.context);
    } else if (route.startsWith(AppRouter.tileLaunchPrefix)) {
      final page = AppRouter.routeForTile(route.substring(AppRouter.tileLaunchPrefix.length));
      if (page != null) navigator.pushNamed(page);
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _launchSub.cancel();
    _setupBloc.close();
    _dnsBloc.close();
    _displayBloc.close();
    _networkBloc.close();
    _quickTextsBloc.close();
    _profilesBloc.close();
    _paymentQrBloc.close();
    _bsScriptCubit.close();
    _tileMessageCubit.close();
    _themeCubit.close();
    _caffeineCubit.close();
    _batteryCubit.close();
    _updateCubit.close();
    _closedTestingCubit.close();
    _emailSubmissionService.dispose();
    _screenTimeBloc.close();
    _publicModeBloc.close();
    _volumeBloc.close();
    _remindersBloc.close();
    _notificationVaultBloc.close();
    _dataPackCubit.close();
    widget.channel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: _setupRepository),
        RepositoryProvider.value(value: _updateRepository),
        RepositoryProvider.value(value: _emailSubmissionService),
        RepositoryProvider.value(value: _closedTestingRepository),
        RepositoryProvider.value(value: _screenTimeRepository),
        RepositoryProvider.value(value: _publicModeRepository),
        RepositoryProvider.value(value: _volumeRepository),
        RepositoryProvider.value(value: _remindersRepository),
        RepositoryProvider.value(value: _notificationVaultRepository),
        RepositoryProvider.value(value: _backupRepository),
        RepositoryProvider.value(value: widget.channel),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _setupBloc),
          BlocProvider.value(value: _dnsBloc),
          BlocProvider.value(value: _displayBloc),
          BlocProvider.value(value: _networkBloc),
          BlocProvider.value(value: _quickTextsBloc),
          BlocProvider.value(value: _profilesBloc),
          BlocProvider.value(value: _paymentQrBloc),
          BlocProvider.value(value: _volumeBloc),
          BlocProvider.value(value: _remindersBloc),
          BlocProvider.value(value: _notificationVaultBloc),
          BlocProvider.value(value: _dataPackCubit),
          BlocProvider.value(value: _bsScriptCubit),
          BlocProvider.value(value: _tileMessageCubit),
          BlocProvider.value(value: _themeCubit),
          BlocProvider.value(value: _caffeineCubit),
          BlocProvider.value(value: _batteryCubit),
          BlocProvider.value(value: _updateCubit),
          BlocProvider.value(value: _closedTestingCubit),
          BlocProvider.value(value: _screenTimeBloc),
          BlocProvider.value(value: _publicModeBloc),
        ],
        // Key clicks stay quiet while the phone is on silent or vibrate.
        child: BlocListener<VolumeBloc, VolumeState>(
          listenWhen: (a, b) => a.snapshot.ringerMode != b.snapshot.ringerMode,
          listener: (_, state) =>
              Sfx.silencedByRinger = state.snapshot.ringerMode != RingerMode.normal,
          child: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                title: 'Switchly',
                navigatorKey: _navigatorKey,
                theme: _lightTheme,
                darkTheme: _darkTheme,
                themeMode: themeMode,
                initialRoute: AppRouter.root,
                onGenerateRoute: AppRouter.onGenerateRoute,
                builder: (context, child) => PaperGrainOverlay(child: child!),
              );
            },
          ),
        ),
      ),
    );
  }
}
