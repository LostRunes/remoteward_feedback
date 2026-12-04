import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_palette.dart';

/// The selected look, saved on the device.
class ThemeCubit extends Cubit<AppThemeVariant> {
  ThemeCubit(this._prefs) : super(_read(_prefs));

  static const _key = 'theme_variant';
  final SharedPreferences _prefs;

  static AppThemeVariant _read(SharedPreferences prefs) =>
      AppThemeVariant.values.asNameMap()[prefs.getString(_key)] ??
      AppThemeVariant.calmTeal;

  Future<void> select(AppThemeVariant variant) async {
    emit(variant);
    await _prefs.setString(_key, variant.name);
  }
}
