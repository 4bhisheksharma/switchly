// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../calendar/presentation/calendar_screen.dart';
import '../../closed_testing/cubit/closed_testing_cubit.dart';
import '../../closed_testing/presentation/closed_testing_dialog.dart';
import '../../payment_qr/presentation/payment_qr_screen.dart';
import '../../public_mode/presentation/widgets/public_mode_guard.dart';
import '../../reminders/bloc/reminders_bloc.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import 'home_screen.dart';

/// Top-level app shell with a clean bottom navigation bar for frequently used features.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  bool _autoPromptTriggered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowClosedTestingPrompt();
    });
  }

  void _maybeShowClosedTestingPrompt([ClosedTestingState? state]) {
    if (!mounted || _autoPromptTriggered) return;
    ClosedTestingState? effective = state;
    if (effective == null) {
      try {
        effective = context.read<ClosedTestingCubit>().state;
      } catch (_) {
        return;
      }
    }
    if (!effective.shouldShowAutoPrompt) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;

    _autoPromptTriggered = true;
    showClosedTestingDialog(context, fromAutoPrompt: true);
  }

  void _selectTab(int index) {
    if (_index == index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final upcomingCount = context.select((RemindersBloc bloc) => bloc.state.upcomingCount);

    ClosedTestingCubit? closedTestingCubit;
    try {
      closedTestingCubit = context.read<ClosedTestingCubit>();
    } catch (_) {
      closedTestingCubit = null;
    }

    final scaffold = PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) {
          setState(() => _index = 0);
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HeroMode(
              enabled: _index == 0,
              child: HomeScreen(
                onOpenCalendarTab: () => _selectTab(1),
                onOpenPayQrTab: () => _selectTab(2),
                onOpenRemindersTab: () => _selectTab(3),
              ),
            ),
            HeroMode(enabled: _index == 1, child: const CalendarScreen()),
            HeroMode(
              enabled: _index == 2,
              child: const PublicModeGuard(tileId: 'payment_qr', child: PaymentQrScreen()),
            ),
            HeroMode(enabled: _index == 3, child: const RemindersScreen()),
            HeroMode(enabled: _index == 4, child: const SettingsScreen()),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: scheme.outlineVariant, width: 1),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _selectTab,
            destinations: [
              const NavigationDestination(
                icon: Icon(Symbols.dashboard_rounded),
                selectedIcon: Icon(Symbols.dashboard_rounded, fill: 1),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Symbols.calendar_month_rounded),
                selectedIcon: Icon(Symbols.calendar_month_rounded, fill: 1),
                label: 'Calendar',
              ),
              const NavigationDestination(
                icon: Icon(Symbols.qr_code_2_rounded),
                selectedIcon: Icon(Symbols.qr_code_2_rounded, fill: 1),
                label: 'Pay QR',
              ),
              NavigationDestination(
                icon: Badge.count(
                  count: upcomingCount,
                  isLabelVisible: upcomingCount > 0,
                  child: const Icon(Symbols.notifications_rounded),
                ),
                selectedIcon: Badge.count(
                  count: upcomingCount,
                  isLabelVisible: upcomingCount > 0,
                  child: const Icon(Symbols.notifications_active_rounded, fill: 1),
                ),
                label: 'Reminders',
              ),
              const NavigationDestination(
                icon: Icon(Symbols.settings_rounded),
                selectedIcon: Icon(Symbols.settings_rounded, fill: 1),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );

    if (closedTestingCubit == null) return scaffold;

    return BlocListener<ClosedTestingCubit, ClosedTestingState>(
      bloc: closedTestingCubit,
      listenWhen: (prev, next) =>
          !_autoPromptTriggered && next.shouldShowAutoPrompt && next != prev,
      listener: (context, state) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _maybeShowClosedTestingPrompt(state);
        });
      },
      child: scaffold,
    );
  }
}
