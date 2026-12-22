package com.example.roeya

import android.content.Intent
import android.os.Build
import io.flutter.plugin.common.MethodChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var media: RoeyaMediaChannel? = null
    private var projects: RoeyaProjectChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "roeya/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "isEmulator") {
                    result.success(Build.HARDWARE in setOf("goldfish", "ranchu") ||
                        Build.PRODUCT.startsWith("sdk_gphone") || Build.PRODUCT.startsWith("sdk_phone"))
                } else {
                    result.notImplemented()
                }
            }
        media = RoeyaMediaChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        projects = RoeyaProjectChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        media?.close()
        media = null
        projects?.close()
        projects = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("FlutterActivity delegates chooser results through onActivityResult")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (media?.acceptResult(requestCode, resultCode, data?.data) != true) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
