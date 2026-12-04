import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/view/login_page.dart';
import '../features/auth/view/splash_page.dart';
import '../features/feedback/view/user_details_page.dart';

abstract final class Routes {
  static const splash = '/';
  static const login = '/login';
  static const userDetails = '/feedback/user';
}

/// Every route except splash and login needs the device owner's session.
GoRouter buildRouter(AuthBloc authBloc) => GoRouter(
      initialLocation: Routes.splash,
      refreshListenable: _StreamListenable(authBloc.stream),
      redirect: (context, state) {
        final at = state.matchedLocation;
        return switch (authBloc.state) {
          AuthInitial() => at == Routes.splash ? null : Routes.splash,
          Authenticated() => at == Routes.splash || at == Routes.login
              ? Routes.userDetails
              : null,
          _ => at == Routes.login ? null : Routes.login,
        };
      },
      routes: [
        GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
        GoRoute(path: Routes.login, builder: (_, _) => const LoginPage()),
        GoRoute(
          path: Routes.userDetails,
          builder: (_, _) => const UserDetailsPage(),
        ),
      ],
    );

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
