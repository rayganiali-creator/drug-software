package health.medsmarter.medsmarter_mobile

import android.content.ActivityNotFoundException
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "medsmarter/support")
            .setMethodCallHandler { call, result ->
                if (call.method != "share") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val text = call.arguments as? String
                if (text.isNullOrBlank()) {
                    result.error("empty", "No support message", null)
                    return@setMethodCallHandler
                }
                val message = Intent(Intent.ACTION_SEND)
                    .setType("text/plain")
                    .putExtra(Intent.EXTRA_TEXT, text)
                try {
                    startActivity(Intent.createChooser(message, null))
                    result.success(null)
                } catch (_: ActivityNotFoundException) {
                    result.error("unavailable", "No sharing app is available", null)
                }
            }
    }
}
