package com.aktasilyas.founder_os

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Paylaşım hedefi (KAPSAM §5.2), eklentisiz.
 *
 * - `SEND` + `text/plain` ya da `application/json`: `EXTRA_TEXT` okunur ya da
 *   `EXTRA_STREAM` `contentResolver` ile en fazla [MAX_SHARE_BYTES] + 1 bayt
 *   belleğe okunur. Sınır aşılırsa `tooLarge`; fazlası hiç tamponlanmaz.
 * - Hiçbir dosya yazılmaz (gönderenin verdiği ad yalnız etikettir).
 * - Yalnız başka uygulamanın `content://` adresi açılır ([isForeignContentUri]).
 * - Son kullanılanlardan açılış (`FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY`) ve süreç
 *   ölümü sonrası geri yükleme (`savedInstanceState != null`) yok sayılır; okunan
 *   niyet `MAIN` ile değiştirilir, aynı dosya ikinci kez önerilmez.
 * - Soğuk başlangıç paylaşımı `getInitialShare` ile, sonrakiler olay kanalıyla
 *   gider; Dart dinlemeden gelen paylaşım kuyrukta bekler.
 *
 * Mesaj biçimi Dart'taki `shareFromMessage` ile aynıdır.
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "FounderOsShare"
        private const val METHOD_CHANNEL = "founder_os/share"
        private const val EVENT_CHANNEL = "founder_os/share/events"

        /** Dart dinlemeden gelen sıcak paylaşımlardan en fazla bu kadarı tutulur. */
        private const val MAX_QUEUED_SHARES = 3

        /** Dart `maxImportReadBytes` ile aynı: 1 MB + 3 bayt BOM payı. */
        const val MAX_SHARE_BYTES = 1024 * 1024 + 3
    }

    private val main = Handler(Looper.getMainLooper())
    private val io: ExecutorService = Executors.newSingleThreadExecutor()

    // Soğuk başlangıç paylaşımı: okunuyor mu, sonucu ve sonucu bekleyen çağrılar.
    private var initialPending = false
    private var initialResetWhilePending = false
    private var initialShare: Map<String, Any?>? = null
    private val initialWaiters = mutableListOf<MethodChannel.Result>()

    private var eventSink: EventChannel.EventSink? = null
    private val queued = mutableListOf<Map<String, Any?>>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val incoming = intent
        if (savedInstanceState == null && isFreshShare(incoming)) {
            initialPending = true
            readShareAsync(incoming) { read ->
                initialPending = false
                val share = if (initialResetWhilePending) null else read
                initialShare = share
                initialWaiters.forEach { it.success(share) }
                initialWaiters.clear()
            }
        }
        consume(incoming)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (isFreshShare(intent)) {
            readShareAsync(intent) { share -> deliver(share) }
        }
        consume(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialShare" ->
                    if (initialPending) initialWaiters.add(result) else result.success(initialShare)
                "reset" -> {
                    if (initialPending) initialResetWhilePending = true
                    initialShare = null
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                eventSink = events
                queued.forEach { events.success(it) }
                queued.clear()
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    override fun onDestroy() {
        io.shutdownNow()
        super.onDestroy()
    }

    private fun deliver(share: Map<String, Any?>) {
        val sink = eventSink
        if (sink != null) {
            sink.success(share)
            return
        }
        // Her biri ~1 MB olabilir: yalnız en yeni birkaçı tutulur, eskisi düşer.
        queued.add(share)
        while (queued.size > MAX_QUEUED_SHARES) queued.removeAt(0)
    }

    private fun isFreshShare(intent: Intent?): Boolean {
        if (intent == null || intent.action != Intent.ACTION_SEND) return false
        return intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0
    }

    /** Okunan niyeti `MAIN` ile değiştirir; yeniden teslim aynı dosyayı vermez. */
    private fun consume(intent: Intent?) {
        if (intent?.action == Intent.ACTION_SEND) {
            setIntent(Intent(Intent.ACTION_MAIN).setPackage(packageName))
        }
    }

    /** İçerik sağlayıcısı (ör. Drive) yavaş olabilir: okuma arka planda. */
    private fun readShareAsync(intent: Intent, done: (Map<String, Any?>) -> Unit) {
        val type = intent.type
        val text: String?
        val stream: Uri?
        try {
            // Bazı uygulamalar EXTRA_TEXT'i CharSequence olarak koyar.
            text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
            stream = streamUri(intent)
        } catch (e: Exception) {
            // Bozuk ekler (ör. BadParcelableException) okunamaz paylaşımdır.
            Log.w(TAG, "paylasim ekleri okunamadi", e)
            main.post { done(unreadable()) }
            return
        }
        io.execute {
            val share = try {
                readShare(type, text, stream)
            } catch (e: Exception) {
                Log.w(TAG, "paylasim okunamadi", e)
                unreadable()
            }
            main.post { done(share) }
        }
    }

    private fun readShare(type: String?, text: String?, stream: Uri?): Map<String, Any?> {
        if (type != "text/plain" && type != "application/json") return unreadable()
        if (stream != null) {
            if (!isForeignContentUri(stream)) return unreadable()
            val bytes = readCapped(stream) ?: return mapOf("kind" to "tooLarge")
            return mapOf("kind" to "file", "name" to displayName(stream), "bytes" to bytes)
        }
        if (text != null) return mapOf("kind" to "text", "text" to text)
        return unreadable()
    }

    /**
     * Yalnız başka bir uygulamanın `content://` sağlayıcısı okunur.
     * `openInputStream` `file://` ve `android.resource://` adreslerini ve bu
     * uygulamanın kendi (dışa açık olmayan) sağlayıcılarını uygulamanın kendi
     * kimliğiyle açar; gönderen böylece Founder OS'un özel dosyalarını (veritabanı
     * dahil) "paylaşılan dosya" olarak okutabilirdi. Bu yüzden: şema `content`
     * değilse ya da yetki (`<kullanıcı>@` öneki atılmış) bu paket adına eşit ya
     * da `<paket>.` ile başlıyorsa akış hiç açılmaz, paylaşım okunamaz sayılır.
     */
    private fun isForeignContentUri(uri: Uri): Boolean {
        if (!"content".equals(uri.scheme, ignoreCase = true)) return false
        val authority = uri.authority?.substringAfterLast('@')?.lowercase() ?: return false
        if (authority.isEmpty()) return false
        val own = packageName.lowercase()
        return authority != own && !authority.startsWith("$own.")
    }

    /** En fazla [MAX_SHARE_BYTES] bayt; aşılırsa `null` ve okuma durur. */
    private fun readCapped(uri: Uri): ByteArray? {
        val input = contentResolver.openInputStream(uri) ?: throw IllegalStateException("akis yok")
        input.use { s ->
            val out = ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (true) {
                val room = MAX_SHARE_BYTES + 1 - out.size()
                if (room <= 0) return null
                val n = s.read(buffer, 0, minOf(buffer.size, room))
                if (n < 0) break
                out.write(buffer, 0, n)
            }
            return if (out.size() > MAX_SHARE_BYTES) null else out.toByteArray()
        }
    }

    private fun displayName(uri: Uri): String? {
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { c ->
                    if (c.moveToFirst() && !c.isNull(0)) {
                        return c.getString(0).substringAfterLast('/')
                    }
                }
        } catch (e: Exception) {
            Log.w(TAG, "dosya adi alinamadi", e)
        }
        return uri.lastPathSegment?.substringAfterLast('/')
    }

    private fun streamUri(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

    private fun unreadable(): Map<String, Any?> = mapOf("kind" to "unreadable")
}
