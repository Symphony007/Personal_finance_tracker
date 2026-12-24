import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Real app version and build number read from the host OS package metadata.
class AppVersionInfo {
  const AppVersionInfo({required this.version, required this.buildNumber});

  final String version;
  final String buildNumber;

  String get displayLabel => buildNumber.isEmpty
      ? 'Version $version'
      : 'Version $version · Build $buildNumber';
}

/// Abstraction over platform package version lookup so preview and tests never
/// require a native plugin or hardcoded duplicate version string.
abstract interface class AppInfoClient {
  Future<AppVersionInfo?> loadVersion();
}

/// Safe fallback returning `null` when running outside Android (e.g. preview
/// or unit tests).
class NoopAppInfoClient implements AppInfoClient {
  const NoopAppInfoClient();

  @override
  Future<AppVersionInfo?> loadVersion() async => null;
}

/// Test/preview stub returning a fixed [AppVersionInfo].
class FixedAppInfoClient implements AppInfoClient {
  const FixedAppInfoClient(this.info);

  final AppVersionInfo? info;

  @override
  Future<AppVersionInfo?> loadVersion() async => info;
}

/// Android implementation reading `versionName` and `longVersionCode` directly
/// from `PackageManager` via a read-only platform channel (zero permissions).
class AndroidAppInfoClient implements AppInfoClient {
  const AndroidAppInfoClient();

  static const MethodChannel _channel = MethodChannel(
    'dev.deep.koshya/app_info',
  );

  @override
  Future<AppVersionInfo?> loadVersion() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getAppVersion',
      );
      final version = (raw?['version'] as String?)?.trim() ?? '';
      final buildNumber = (raw?['buildNumber'] as String?)?.trim() ?? '';
      if (version.isEmpty) return null;
      return AppVersionInfo(version: version, buildNumber: buildNumber);
    } catch (_) {
      return null;
    }
  }
}

/// Overridden in `lib/main.dart` with [AndroidAppInfoClient].
final appInfoClientProvider = Provider<AppInfoClient>(
  (ref) => const NoopAppInfoClient(),
);

/// Loads real OS-reported app version/build info once for the About screen.
final appVersionInfoProvider = FutureProvider<AppVersionInfo?>((ref) {
  return ref.watch(appInfoClientProvider).loadVersion();
});
