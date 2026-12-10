package health.medsmarter.medsmarter_mobile

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var documentResult: MethodChannel.Result? = null
    private val documentRequest = 4201

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != documentRequest) return

        val result = documentResult ?: return
        documentResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val name = contentResolver.query(
                uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null
            )?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
            result.success(mapOf("name" to (name ?: "Document"), "uri" to uri.toString()))
        } catch (_: SecurityException) {
            result.error("unavailable", "Cannot access the selected document", null)
        }
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "medsmarter/chat_documents")
            .setMethodCallHandler { call, result ->
                when {
                    call.method != "pick" -> result.notImplemented()
                    documentResult != null -> result.error("busy", "Document picker is open", null)
                    else -> {
                        val picker = Intent(Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("*/*")
                        documentResult = result
                        try {
                            startActivityForResult(picker, documentRequest)
                        } catch (_: ActivityNotFoundException) {
                            documentResult = null
                            result.error("unavailable", "Document picker is unavailable", null)
                        }
                    }
                }
            }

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
