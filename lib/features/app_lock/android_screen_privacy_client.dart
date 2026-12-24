import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';

/// Android platform-channel implementation toggling `FLAG_SECURE` to hide
/// Koshya in the recent-apps switcher and block screenshots.
class AndroidScreenPrivacyClient implements ScreenPrivacyClient {
  const AndroidScreenPrivacyClient();

  static const MethodChannel _channel = MethodChannel(
    'dev.deep.koshya/privacy',
  );

  @override
  Future<void> setHideInRecents(bool enabled) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('setHideInRecents', <String, bool>{
        'enabled': enabled,
      });
    } catch (_) {
      // Ignore safely if channel is unavailable (e.g. unit test environment).
    }
  }
}
