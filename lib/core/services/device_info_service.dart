import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../data/models/feedback_models.dart';

/// Describes this phone for the "User Device" column. Cached after the
/// first call.
class DeviceInfoService {
  DeviceInfoService(this._deviceInfo);

  final DeviceInfoPlugin _deviceInfo;
  DeviceDetails? _cached;

  Future<DeviceDetails> current() async {
    if (_cached != null) return _cached!;
    final pkg = await PackageInfo.fromPlatform();
    final appVersion = '${pkg.version}+${pkg.buildNumber}';

    if (Platform.isAndroid) {
      final a = await _deviceInfo.androidInfo;
      return _cached = DeviceDetails(
        model: '${_capitalise(a.manufacturer)} ${a.model}',
        osVersion: 'Android ${a.version.release} (SDK ${a.version.sdkInt})',
        appVersion: appVersion,
      );
    }
    if (Platform.isIOS) {
      final i = await _deviceInfo.iosInfo;
      return _cached = DeviceDetails(
        model: i.utsname.machine,
        osVersion: '${i.systemName} ${i.systemVersion}',
        appVersion: appVersion,
      );
    }
    return _cached = DeviceDetails(
      model: Platform.operatingSystem,
      osVersion: Platform.operatingSystemVersion,
      appVersion: appVersion,
    );
  }

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
