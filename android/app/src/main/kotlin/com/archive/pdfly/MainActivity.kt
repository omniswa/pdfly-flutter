package com.archive.pdfly

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val io = Executors.newSingleThreadExecutor()
    private val pending = mutableListOf<Map<String, String>>()
    private var dartReady = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeInitial" -> {
                    dartReady = true
                    val out = ArrayList(pending)
                    pending.clear()
                    result.success(out)
                }
                else -> result.notImplemented()
            }
        }
        channel = ch
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            // Nothing is in flight on a fresh start; clear leftovers from a crash.
            File(cacheDir, DIR).deleteRecursively()
            handle(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handle(intent)
    }

    private fun handle(intent: Intent?) {
        if (intent == null) return
        // Relaunching from Recents replays the old intent; don't re-import it.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val uris = when (intent.action) {
            Intent.ACTION_VIEW -> listOfNotNull(intent.data)
            Intent.ACTION_SEND -> listOfNotNull(streamExtra(intent))
            Intent.ACTION_SEND_MULTIPLE -> streamsExtra(intent)
            else -> emptyList()
        }
        if (uris.isEmpty()) return
        io.execute {
            val files = uris.mapNotNull { copyToCache(it) }
            if (files.isNotEmpty()) runOnUiThread { deliver(files) }
        }
    }

    private fun deliver(files: List<Map<String, String>>) {
        if (dartReady) channel?.invokeMethod("onFiles", files) else pending.addAll(files)
    }

    private fun copyToCache(uri: Uri): Map<String, String>? {
        return try {
            val dir = File(cacheDir, DIR).apply { mkdirs() }
            val target = File(dir, "${UUID.randomUUID()}.pdf")
            val input = contentResolver.openInputStream(uri) ?: return null
            input.use { src -> target.outputStream().use { src.copyTo(it) } }
            mapOf("path" to target.absolutePath, "name" to displayName(uri))
        } catch (e: Exception) {
            null
        }
    }

    private fun displayName(uri: Uri): String {
        if (uri.scheme == "content") {
            try {
                contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                    ?.use { c ->
                        if (c.moveToFirst()) c.getString(0)?.let { return it }
                    }
            } catch (e: Exception) { /* fall through */ }
        }
        return uri.lastPathSegment ?: "document.pdf"
    }

    @Suppress("DEPRECATION")
    private fun streamExtra(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= 33)
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        else intent.getParcelableExtra(Intent.EXTRA_STREAM)

    @Suppress("DEPRECATION")
    private fun streamsExtra(intent: Intent): List<Uri> =
        (if (Build.VERSION.SDK_INT >= 33)
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        else intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)) ?: emptyList()

    companion object {
        private const val CHANNEL = "io.github.omniswa.pdfly/incoming"
        private const val DIR = "incoming"
    }
}