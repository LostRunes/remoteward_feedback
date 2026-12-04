import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/lock/owner_lock_cubit.dart';
import '../features/settings/cubit/settings_cubit.dart';
import 'widgets/notch_nav_bar.dart';

/// The three tabs (Feedback, Entries, Settings) under the notched bar.
/// Entries and Settings are owner-only; leaving the app for a while, or
/// going back to Feedback, locks them again.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const items = [
    NotchNavItem(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Feedback',
    ),
    NotchNavItem(
      icon: Icons.view_agenda_outlined,
      activeIcon: Icons.view_agenda_rounded,
      label: 'Entries',
    ),
    NotchNavItem(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = context.read<OwnerLockCubit>();
    switch (state) {
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        lock.appPaused();
      case AppLifecycleState.resumed:
        lock.appResumed();
      case _:
        break;
    }
  }

  void _select(int i) {
    final shell = widget.shell;
    if (i == 0 && context.read<SettingsCubit>().state.lockOnFeedbackTab) {
      context.read<OwnerLockCubit>().lock();
    }
    // Tapping the current tab again returns to its first page.
    shell.goBranch(i, initialLocation: i == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    // Each tab's own Scaffold handles the keyboard.
    resizeToAvoidBottomInset: false,
    body: widget.shell,
    bottomNavigationBar: NotchNavBar(
      items: HomeShell.items,
      index: widget.shell.currentIndex,
      onTap: _select,
    ),
  );
}
