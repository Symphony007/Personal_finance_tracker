package dev.deep.koshya

import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val privacyChannelName = "dev.deep.koshya/privacy"
    private val appInfoChannelName = "dev.deep.koshya/app_info"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, privacyChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "setHideInRecents") {
                    val rawEnabled = call.argument<Any?>("enabled")
                    if (rawEnabled !is Boolean) {
                        result.error("INVALID_ARGS", "enabled must be a Boolean", null)
                        return@setMethodCallHandler
                    }
                    if (rawEnabled) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, appInfoChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "getAppVersion") {
                    val info = packageManager.getPackageInfo(packageName, 0)
                    val buildNumber = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        info.longVersionCode.toString()
                    } else {
                        @Suppress("DEPRECATION")
                        info.versionCode.toString()
                    }
                    result.success(
                        mapOf(
                            "version" to (info.versionName ?: ""),
                            "buildNumber" to buildNumber,
                        ),
                    )
                } else {
                    result.notImplemented()
                }
            }
    }
}
