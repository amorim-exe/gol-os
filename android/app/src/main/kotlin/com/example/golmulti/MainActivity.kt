package com.example.golmulti

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var bluetooth: BluetoothSerial? = null
    private var media: ExternalMedia? = null
    private var system: SystemControls? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        bluetooth = BluetoothSerial(this, messenger)
        media = ExternalMedia(this, messenger)
        system = SystemControls(this, messenger)
    }

    override fun onResume() {
        super.onResume()
        // The user may have just allowed media access in the system settings.
        media?.start()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        bluetooth?.onPermissionResult(requestCode, grantResults)
    }

    override fun onDestroy() {
        bluetooth?.dispose()
        bluetooth = null
        media?.stop()
        media = null
        super.onDestroy()
    }
}
