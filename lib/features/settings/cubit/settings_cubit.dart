import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/settings/app_settings.dart';
import '../../../core/settings/haptics.dart';

/// App-wide preferences. Changes are saved straight away.
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repository) : super(_repository.load()) {
    Haptics.enabled = state.haptics;
  }

  final SettingsRepository _repository;

  Future<void> update(AppSettings Function(AppSettings s) change) async {
    final next = change(state);
    if (next == state) return;
    Haptics.enabled = next.haptics;
    emit(next);
    await _repository.save(next);
  }
}
