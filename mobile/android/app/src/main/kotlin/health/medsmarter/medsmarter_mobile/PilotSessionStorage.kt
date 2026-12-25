package health.medsmarter.medsmarter_mobile

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal class PilotSessionStorage(context: Context) {
    private val preferences = context.getSharedPreferences("pilot_session", Context.MODE_PRIVATE)

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getKey("medsmarter_pilot_session", null) as? SecretKey
        if (existing != null) return existing
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(KeyGenParameterSpec.Builder(
                "medsmarter_pilot_session",
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
            ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build())
            generateKey()
        }
    }

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, "medsmarter/pilot_session").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "write" -> {
                        val origin = requireNotNull(call.argument<String>("origin"))
                        val token = requireNotNull(call.argument<String>("token"))
                        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                        cipher.init(Cipher.ENCRYPT_MODE, key())
                        cipher.updateAAD(origin.toByteArray(Charsets.UTF_8))
                        val encrypted = cipher.doFinal(token.toByteArray(Charsets.UTF_8))
                        check(preferences.edit()
                            .putString("iv", Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
                            .putString("token", Base64.encodeToString(encrypted, Base64.NO_WRAP))
                            .commit())
                        result.success(null)
                    }
                    "read" -> {
                        val token = preferences.getString("token", null)
                        val iv = preferences.getString("iv", null)
                        if (token == null || iv == null) {
                            result.success(null)
                        } else {
                            val origin = requireNotNull(call.arguments as? String)
                            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                            cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128,
                                Base64.decode(iv, Base64.NO_WRAP)))
                            cipher.updateAAD(origin.toByteArray(Charsets.UTF_8))
                            result.success(cipher.doFinal(Base64.decode(token, Base64.NO_WRAP))
                                .toString(Charsets.UTF_8))
                        }
                    }
                    "clear" -> {
                        check(preferences.edit().clear().commit())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("session_storage", "Session storage unavailable", null)
            }
        }
    }
}
