import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/owner_store.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../services/auth_service.dart';

final GetIt getIt = GetIt.instance;

void configureDependencies() {
  getIt
    ..registerLazySingleton(() => FirebaseAuth.instance)
    ..registerLazySingleton(() => GoogleSignIn.instance)
    ..registerLazySingleton(() => AuthService(getIt(), getIt()))
    ..registerLazySingleton<OwnerStore>(InMemoryOwnerStore.new)
    ..registerLazySingleton(() => AuthRepository(getIt(), getIt()))
    ..registerFactory(() => AuthBloc(getIt()));
}
