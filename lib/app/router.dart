import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/view/login_page.dart';
import '../features/auth/view/splash_page.dart';
import '../features/entries/view/entries_page.dart';
import '../features/feedback/view/feedback_flow_page.dart';

abstract final class Routes {
  static const splash = '/';
  static const login = '/login';
  static const feedback = '/feedback';
  static const entries = '/entries';
}

/// The splash stays up until its animation has played ([splashDone]) and the
/// session is known. After that, every route except login needs the device
/// owner's session.
GoRouter buildRouter(
  AuthBloc authBloc,
  ValueNotifier<bool> splashDone,
) => GoRouter(
  initialLocation: Routes.splash,
  refreshListenable: Listenable.merge([
    _StreamListenable(authBloc.stream),
    splashDone,
  ]),
  redirect: (context, state) {
    final at = state.matchedLocation;
    final auth = authBloc.state;
    if (!splashDone.value || auth is AuthInitial) {
      return at == Routes.splash ? null : Routes.splash;
    }
    if (auth is Authenticated) {
      return at == Routes.splash || at == Routes.login ? Routes.feedback : null;
    }
    return at == Routes.login ? null : Routes.login;
  },
  routes: [
    GoRoute(
      path: Routes.splash,
      builder: (_, _) => SplashPage(onFinished: () => splashDone.value = true),
    ),
    GoRoute(path: Routes.login, builder: (_, _) => const LoginPage()),
    GoRoute(path: Routes.feedback, builder: (_, _) => const FeedbackFlowPage()),
    GoRoute(path: Routes.entries, builder: (_, _) => const EntriesPage()),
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
