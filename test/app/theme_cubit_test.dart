import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/app/theme/app_palette.dart';
import 'package:remoteward_feedback/app/theme/theme_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults to Calm Teal', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = ThemeCubit(await SharedPreferences.getInstance());
    expect(cubit.state, AppThemeVariant.calmTeal);
  });

  test('saves the chosen theme and restores it', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await ThemeCubit(prefs).select(AppThemeVariant.ink);

    expect(ThemeCubit(prefs).state, AppThemeVariant.ink);
  });

  test('ignores an unknown saved value', () async {
    SharedPreferences.setMockInitialValues({'theme_variant': 'neon'});
    final cubit = ThemeCubit(await SharedPreferences.getInstance());
    expect(cubit.state, AppThemeVariant.calmTeal);
  });

  test('palettes lerp halfway between themes', () {
    final mid = AppPalette.calmTeal.lerp(AppPalette.ink, 0.5);
    expect(mid.outlineWidth, 1);
    expect(mid.highlights, hasLength(4));
  });
}
