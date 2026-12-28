package health.medsmarter.medsmarter_mobile

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.OpenableColumns
import java.io.ByteArrayOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        if (packageName.endsWith(".pilot")) {
            window.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private var documentResult: MethodChannel.Result? = null
    private val documentRequest = 4201
    private var photoResult: MethodChannel.Result? = null
    private val photoRequest = 4202

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == photoRequest) {
            val result = photoResult ?: return
            photoResult = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            Thread {
                try {
                    val bytes = contentResolver.openInputStream(uri)?.use { input ->
                        val output = ByteArrayOutputStream()
                        val buffer = ByteArray(8192)
                        var count = input.read(buffer)
                        while (count != -1) {
                            if (output.size() + count > 16 * 1024 * 1024) {
                                throw IllegalArgumentException("Image exceeds 16 MB")
                            }
                            output.write(buffer, 0, count)
                            count = input.read(buffer)
                        }
                        output.toByteArray()
                    } ?: throw IllegalArgumentException("Image is unavailable")
                    result.success(bytes)
                } catch (_: Exception) {
                    result.error("unavailable", "Cannot read the selected image", null)
                }
            }.start()
            return
        }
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
        MethodChannel(engine.dartExecutor.binaryMessenger,"medsmarter/source").setMethodCallHandler { call,result ->
            val uri = android.net.Uri.parse(call.arguments as? String ?: "")
            if(uri.scheme != "https" || uri.host == null || uri.userInfo != null) result.error("invalid","Invalid URL",null)
            else try { startActivity(Intent(Intent.ACTION_VIEW, uri)); result.success(null) } catch (_: ActivityNotFoundException) { result.error("missing","Browser unavailable",null) }
        }
        PilotSessionStorage(this).attach(engine.dartExecutor.binaryMessenger)
        MethodChannel(engine.dartExecutor.binaryMessenger,"medsmarter/dose_alerts").setMethodCallHandler { call, result ->
            when (call.method) {
                "sync" -> {
                    DoseReceiver.update(this,call.argument<List<String>>("lateTimes").orEmpty(),call.argument<Boolean>("english") == true)
                    result.success(DoseReceiver.allowed(this))
                }
                "request" -> {
                    if (android.os.Build.VERSION.SDK_INT >= 33 && !DoseReceiver.allowed(this)) {
                        requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),5711)
                    }
                    result.success(null)
                }
                "clearTeam" -> { TeamJob.clear(this); result.success(null) }
                "team" -> {
                    try {
                        TeamJob.configure(this,call.argument<String>("origin").orEmpty(),call.argument<String>("key").orEmpty(),call.argument<Boolean>("english")==true)
                        result.success(null)
                    } catch (_:Exception){ TeamJob.clear(this);result.error("notifications","Background alerts unavailable",null) }
                }
                "clinical" -> {
                    DoseReceiver.notifyUser(this,true,call.argument<Boolean>("english") == true)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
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

        MethodChannel(engine.dartExecutor.binaryMessenger, "medsmarter/profile_photos")
            .setMethodCallHandler { call, result ->
                when {
                    call.method != "pick" -> result.notImplemented()
                    photoResult != null -> result.error("busy", "Photo picker is open", null)
                    else -> {
                        val picker = Intent(Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType(if (call.argument<Boolean>("pdf") == true) "application/pdf" else "image/*")
                        photoResult = result
                        try {
                            startActivityForResult(picker, photoRequest)
                        } catch (_: ActivityNotFoundException) {
                            photoResult = null
                            result.error("unavailable", "Photo picker is unavailable", null)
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
