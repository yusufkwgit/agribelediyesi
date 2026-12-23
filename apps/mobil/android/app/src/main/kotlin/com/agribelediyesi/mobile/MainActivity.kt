package com.agribelediyesi.mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /** QR ekranı açılmadan önceki parlaklık; null ise değiştirilmemiştir. */
    private var savedBrightness: Float? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BRIGHTNESS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setMax" -> {
                        if (savedBrightness == null) {
                            savedBrightness = window.attributes.screenBrightness
                        }
                        setWindowBrightness(1f)
                        result.success(null)
                    }
                    "restore" -> {
                        savedBrightness?.let { setWindowBrightness(it) }
                        savedBrightness = null
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Yalnızca bu uygulamanın penceresinin parlaklığını değiştirir; sistem
     * ayarına dokunmaz, ek izin gerektirmez. -1 değeri kontrolü sisteme bırakır.
     */
    private fun setWindowBrightness(value: Float) {
        val attributes = window.attributes
        attributes.screenBrightness = value
        window.attributes = attributes
    }

    companion object {
        private const val BRIGHTNESS_CHANNEL = "agri_belediyesi/screen_brightness"
    }
}
