package health.medsmarter.medsmarter_mobile

import android.Manifest
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "medsmarter/dose_alerts")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sync" -> {
                        DoseAlarmReceiver.update(this, call.argument<List<Int>>("minutes").orEmpty(),
                            call.argument<Boolean>("english") ?: false)
                        result.success(DoseAlarmReceiver.canNotify(this))
                    }
                    "request" -> {
                        if (Build.VERSION.SDK_INT >= 33 && !DoseAlarmReceiver.canNotify(this)) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 432)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
