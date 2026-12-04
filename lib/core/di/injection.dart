import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/theme_cubit.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/owner_store.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../services/auth_service.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  getIt
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerLazySingleton(() => FirebaseAuth.instance)
    ..registerLazySingleton(() => GoogleSignIn.instance)
    ..registerLazySingleton(() => AuthService(getIt(), getIt()))
    ..registerLazySingleton<OwnerStore>(InMemoryOwnerStore.new)
    ..registerLazySingleton(() => AuthRepository(getIt(), getIt()))
    ..registerFactory(() => AuthBloc(getIt()))
    ..registerFactory(() => ThemeCubit(getIt()));
}
