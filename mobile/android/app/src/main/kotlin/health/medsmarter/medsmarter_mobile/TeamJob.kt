package health.medsmarter.medsmarter_mobile

import android.app.job.*
import android.content.*
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.net.URL
import java.security.KeyStore
import javax.crypto.*
import javax.crypto.spec.GCMParameterSpec
import javax.net.ssl.HttpsURLConnection
import org.json.JSONObject

/** No session or patient identifiers are retained. The capability can only check for an alert. */
class TeamJob : JobService() {
    companion object {
        private const val id = 5742
        private const val alias = "med.team.v1"
        private fun prefs(c: Context) = c.getSharedPreferences(alias, Context.MODE_PRIVATE)
        private fun key(): SecretKey {
            val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            (store.getKey(alias, null) as? SecretKey)?.let { return it }
            val generator = KeyGenerator.getInstance("AES", "AndroidKeyStore")
            generator.init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
            return generator.generateKey()
        }
        @Synchronized fun clear(c: Context) {
            prefs(c).edit().clear().apply()
            c.getSystemService(JobScheduler::class.java).cancel(id)
            c.getSystemService(android.app.NotificationManager::class.java).cancel(5711)
        }
        @Synchronized fun configure(c: Context, origin: String, token: String, english: Boolean) {
            clear(c)
            if (token.isEmpty()) return
            require(DoseReceiver.allowed(c) && origin.startsWith("https://"))
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE,key())
            val blob = Base64.encodeToString(cipher.iv + cipher.doFinal((origin.trimEnd('/')+"\n"+token).toByteArray()),Base64.NO_WRAP)
            prefs(c).edit().putString("blob",blob).putBoolean("en",english).apply()
            val job = JobInfo.Builder(id,ComponentName(c,TeamJob::class.java))
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY).setPersisted(true).setPeriodic(900000L).build()
            check(c.getSystemService(JobScheduler::class.java).schedule(job)==JobScheduler.RESULT_SUCCESS)
        }
    }
    @Volatile private var running: JobParameters? = null
    override fun onStartJob(params: JobParameters): Boolean {
        val p=prefs(this)
        val blob=p.getString("blob",null) ?: return false
        running=params
        Thread {
            try {
                val bytes=Base64.decode(blob,Base64.NO_WRAP)
                val cipher=Cipher.getInstance("AES/GCM/NoPadding")
                cipher.init(Cipher.DECRYPT_MODE,key(),GCMParameterSpec(128,bytes,0,12))
                val (url,token)=String(cipher.doFinal(bytes,12,bytes.size-12),Charsets.UTF_8).split("\n")
                val con=URL("$url/v1/pulse").openConnection() as HttpsURLConnection
                try {
                    con.connectTimeout=8000
                    con.readTimeout=8000
                    con.instanceFollowRedirects=false
                    con.requestMethod="POST"
                    con.setRequestProperty("Authorization","Bearer $token")
                    con.setRequestProperty("Content-Type","application/json")
                    con.doOutput=true
                    con.outputStream.use { it.write("{}".toByteArray()) }
                    val status=con.responseCode
                    val hash=if(status==200) JSONObject(con.inputStream.bufferedReader().use { it.readText() }).getString("event") else ""
                    synchronized(Companion) {
                        if(running===params && p.getString("blob",null)==blob) {
                            if(status==401) clear(this)
                            else if(status==200 && DoseReceiver.allowed(this)) {
                                if(hash.isNotEmpty() && hash!=p.getString("seen",""))DoseReceiver.notifyUser(this,true,p.getBoolean("en",false))
                                p.edit().putString("seen",hash).apply()
                            }
                        }
                    }
                } finally { con.disconnect() }
            } catch (_:Exception) { /* Retry on next scheduled check, without logging secrets. */ }
            finally { if(running===params)jobFinished(params,false) }
        }.start()
        return true
    }
    override fun onStopJob(params:JobParameters): Boolean {running=null;return false}
}
