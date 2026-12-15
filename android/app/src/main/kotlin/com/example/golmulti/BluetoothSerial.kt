package com.example.golmulti

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.UUID
import java.util.concurrent.Executors

/**
 * Minimal Bluetooth Classic serial port (SPP/RFCOMM) for ELM327 OBD-II
 * adapters. Only already-paired devices are used, so no scanning is needed.
 *
 * Methods (channel "g5os/bt"): isAvailable, isEnabled, ensurePermission,
 * bondedDevices, connect(address), write(data), disconnect, openSettings.
 * Events (channel "g5os/bt/events"): {"type":"data","data":String} and
 * {"type":"closed"}.
 */
class BluetoothSerial(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        private val SPP_UUID: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
        const val PERMISSION_REQUEST = 4242
    }

    private val main = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()
    private var socket: BluetoothSocket? = null
    private var reader: Thread? = null
    private var events: EventChannel.EventSink? = null
    private var pendingPermission: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "g5os/bt").setMethodCallHandler(this)
        EventChannel(messenger, "g5os/bt/events").setStreamHandler(this)
    }

    private val adapter: BluetoothAdapter?
        get() = (activity.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter

    private fun hasPermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            activity.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) ==
            PackageManager.PERMISSION_GRANTED

    fun onPermissionResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != PERMISSION_REQUEST) return
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        pendingPermission?.success(granted)
        pendingPermission = null
    }

    @SuppressLint("MissingPermission")
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(adapter != null)
            "isEnabled" -> result.success(adapter?.isEnabled == true)
            "ensurePermission" -> {
                if (hasPermission()) {
                    result.success(true)
                } else {
                    pendingPermission = result
                    activity.requestPermissions(
                        arrayOf(Manifest.permission.BLUETOOTH_CONNECT), PERMISSION_REQUEST)
                }
            }
            "bondedDevices" -> {
                if (!hasPermission()) return result.error("permission", "Bluetooth permission denied", null)
                val list = adapter?.bondedDevices.orEmpty().map {
                    mapOf("name" to (it.name ?: it.address), "address" to it.address)
                }
                result.success(list)
            }
            "connect" -> connect(call.argument<String>("address")!!, result)
            "write" -> write(call.argument<String>("data")!!, result)
            "disconnect" -> {
                close()
                result.success(null)
            }
            "openSettings" -> {
                activity.startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    @SuppressLint("MissingPermission")
    private fun connect(address: String, result: MethodChannel.Result) {
        if (!hasPermission()) return result.error("permission", "Bluetooth permission denied", null)
        val bt = adapter ?: return result.error("unavailable", "No Bluetooth adapter", null)
        close()
        io.execute {
            try {
                bt.cancelDiscovery()
                val device = bt.getRemoteDevice(address)
                val s = openSocket(device)
                socket = s
                startReader(s)
                main.post { result.success(null) }
            } catch (e: Exception) {
                close()
                main.post { result.error("connect", e.message ?: "Connection failed", null) }
            }
        }
    }

    /** Cheap ELM327 clones need different socket flavours; try them in turn. */
    @SuppressLint("MissingPermission")
    private fun openSocket(device: BluetoothDevice): BluetoothSocket {
        val attempts = listOf<() -> BluetoothSocket>(
            { device.createRfcommSocketToServiceRecord(SPP_UUID) },
            { device.createInsecureRfcommSocketToServiceRecord(SPP_UUID) },
            {
                device.javaClass.getMethod("createRfcommSocket", Int::class.javaPrimitiveType)
                    .invoke(device, 1) as BluetoothSocket
            },
        )
        var last: Exception? = null
        for (make in attempts) {
            var s: BluetoothSocket? = null
            try {
                s = make()
                s.connect()
                return s
            } catch (e: Exception) {
                last = e
                try { s?.close() } catch (_: IOException) {}
            }
        }
        throw last ?: IOException("Connection failed")
    }

    private fun startReader(s: BluetoothSocket) {
        reader = Thread {
            val buffer = ByteArray(1024)
            try {
                val input = s.inputStream
                while (!Thread.currentThread().isInterrupted) {
                    val n = input.read(buffer)
                    if (n < 0) break
                    val text = String(buffer, 0, n, Charsets.US_ASCII)
                    main.post { events?.success(mapOf("type" to "data", "data" to text)) }
                }
            } catch (_: IOException) {
                // Socket closed or adapter unplugged.
            }
            if (socket === s) {
                close()
                main.post { events?.success(mapOf("type" to "closed")) }
            }
        }.apply { isDaemon = true; start() }
    }

    private fun write(data: String, result: MethodChannel.Result) {
        val s = socket ?: return result.error("closed", "Not connected", null)
        io.execute {
            try {
                s.outputStream.write(data.toByteArray(Charsets.US_ASCII))
                s.outputStream.flush()
                main.post { result.success(null) }
            } catch (e: IOException) {
                close()
                main.post {
                    events?.success(mapOf("type" to "closed"))
                    result.error("write", e.message ?: "Write failed", null)
                }
            }
        }
    }

    private fun close() {
        val s = socket
        socket = null
        reader?.interrupt()
        reader = null
        try { s?.close() } catch (_: IOException) {}
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
        events = sink
    }

    override fun onCancel(arguments: Any?) {
        events = null
    }

    fun dispose() {
        close()
        io.shutdown()
    }
}
