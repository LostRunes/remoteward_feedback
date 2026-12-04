import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/di/injection.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/lock/owner_lock_cubit.dart';
import '../features/settings/cubit/settings_cubit.dart';
import '../features/tags/cubit/tags_cubit.dart';
import 'router.dart';
import 'theme/app_palette.dart';
import 'theme/app_theme.dart';
import 'theme/theme_cubit.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthBloc _authBloc = getIt<AuthBloc>()..add(const AuthStarted());
  late final ThemeCubit _themeCubit = getIt<ThemeCubit>();
  late final SettingsCubit _settingsCubit = getIt<SettingsCubit>();
  late final TagsCubit _tagsCubit = getIt<TagsCubit>()..load();
  late final OwnerLockCubit _lockCubit = getIt<OwnerLockCubit>();
  final _splashDone = ValueNotifier(false);
  late final GoRouter _router = buildRouter(_authBloc, _splashDone);

  @override
  void dispose() {
    _router.dispose();
    _splashDone.dispose();
    _authBloc.close();
    _themeCubit.close();
    _settingsCubit.close();
    _tagsCubit.close();
    _lockCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider.value(value: _themeCubit),
        BlocProvider.value(value: _settingsCubit),
        BlocProvider.value(value: _tagsCubit),
        BlocProvider.value(value: _lockCubit),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        // Signing out always locks the owner-only tabs.
        listenWhen: (_, s) => s is! Authenticated,
        listener: (_, _) => _lockCubit.lock(),
        child: BlocBuilder<ThemeCubit, AppThemeVariant>(
          builder: (context, variant) => MaterialApp.router(
            title: 'RemoteWard Feedback',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(variant.palette),
            themeAnimationDuration: const Duration(milliseconds: 450),
            themeAnimationCurve: Curves.easeInOut,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
