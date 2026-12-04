import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/theme_cubit.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/export_repository.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/repositories/owner_store.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/entries/bloc/entries_bloc.dart';
import '../../features/entries/bloc/entry_media_cubit.dart';
import '../../features/export/bloc/export_bloc.dart';
import '../../features/feedback/bloc/feedback_flow_bloc.dart';
import '../database/app_database.dart';
import '../database/feedback_dao.dart';
import '../database/owner_dao.dart';
import '../services/auth_service.dart';
import '../services/biometric_service.dart';
import '../services/csv_export_service.dart';
import '../services/device_info_service.dart';
import '../services/media_picker_service.dart';
import '../services/storage_service.dart';

final GetIt getIt = GetIt.instance;

/// Registers everything once at start-up. Blocs are factories (one per
/// screen); services, DAOs and repositories are singletons.
Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  final database = await AppDatabase.open();

  getIt
    // Platform and plugins
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<AppDatabase>(database)
    ..registerLazySingleton(() => FirebaseAuth.instance)
    ..registerLazySingleton(() => GoogleSignIn.instance)
    ..registerLazySingleton(ImagePicker.new)
    ..registerLazySingleton(LocalAuthentication.new)
    ..registerLazySingleton(DeviceInfoPlugin.new)
    // Database layer
    ..registerLazySingleton(() => OwnerDao(getIt()))
    ..registerLazySingleton<OwnerStore>(() => getIt<OwnerDao>())
    ..registerLazySingleton(() => FeedbackDao(getIt()))
    // Services
    ..registerLazySingleton(() => AuthService(getIt(), getIt()))
    ..registerLazySingleton(StorageService.new)
    ..registerLazySingleton(() => MediaPickerService(getIt()))
    ..registerLazySingleton(() => BiometricService(getIt()))
    ..registerLazySingleton(() => DeviceInfoService(getIt()))
    ..registerLazySingleton(CsvExportService.new)
    // Repositories
    ..registerLazySingleton(() => AuthRepository(getIt(), getIt()))
    ..registerLazySingleton(() => FeedbackRepository(getIt(), getIt(), getIt()))
    ..registerLazySingleton(() => ExportRepository(getIt(), getIt(), getIt()))
    // Blocs
    ..registerFactory(() => AuthBloc(getIt()))
    ..registerFactory(() => ThemeCubit(getIt()))
    ..registerFactory(() => FeedbackFlowBloc(getIt(), getIt()))
    ..registerFactory(() => ExportBloc(getIt(), getIt(), getIt()))
    ..registerFactory(() => EntriesBloc(getIt(), getIt()))
    ..registerFactory(() => EntryMediaCubit(getIt()));
}
