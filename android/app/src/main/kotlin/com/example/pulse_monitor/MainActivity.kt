package com.example.pulse_monitor

import DialogCodes
import DialogCodes.ERROR_BLE_SCANNER_UNAVAILABLE
import DialogCodes.REQUEST_BLUETOOTH_PERMISSIONS
import DialogCodes.REQUEST_ENABLE_BLUETOOTH
import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Intent
import android.content.pm.PackageManager
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import com.example.pulse_monitor.ChannelCodes.BATTERY_METHOD_CHANNEL
import com.example.pulse_monitor.ChannelCodes.BLE_EVENT_CHANNEL
import com.example.pulse_monitor.ChannelCodes.BLE_METHOD_CHANNEL
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel


class MainActivity : FlutterActivity() {
    private var bluetoothAdapter: BluetoothAdapter? = null
    private var eventSink: EventChannel.EventSink? = null
    private var isScanning = false
    private val scanHandler = Handler(Looper.getMainLooper())
    private val SCAN_DURATION_MS = 10_000L

    private val scanTimeoutTask = Runnable {
        handleStopScan(null)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestPhoneState(null)
    }

    override fun onDestroy() {
        eventSink = null
        handleStopScan(null)
        bluetoothAdapter = null
        scanHandler.removeCallbacks(scanTimeoutTask)
        super.onDestroy()
    }

    @SuppressLint("MissingPermission")
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val bluetoothManager = getSystemService(BluetoothManager::class.java)
        bluetoothAdapter = bluetoothManager?.adapter

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BATTERY_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getBatteryLevel" -> getBattery(result)
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLE_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startScan" -> handleStartScan(result)
                "stopScan" -> handleStopScan(result)
                "getPairedDevices" -> handleGetPairedDevices(result)
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLE_EVENT_CHANNEL
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    eventSink = events  // Save the "stream pipe" to send data
                }

                override fun onCancel(arguments: Any?) {
                    handleStopScan(null)
                    eventSink = null  // Close the pipe when done
                }
            }
        )
    }


    private fun getBattery(result: MethodChannel.Result) {
        val batteryLevel = getBatteryLevel()

        if (batteryLevel != -1) {
            result.success(batteryLevel)
        } else {
            result.error("UNAVAILABLE", "Battery level not available.", null)
        }
    }


    private fun getBatteryLevel(): Int {
        val batteryManager = getSystemService(BATTERY_SERVICE) as BatteryManager
        val batteryLevel = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        return if (batteryLevel in 1..100) batteryLevel else -1;
    }

    private val scanCallback = object : ScanCallback() {

        @SuppressLint("MissingPermission")
        override fun onScanResult(
            callbackType: Int,
            result: ScanResult
        ) {
            val device = result.device

            val paired = device.bondState == BluetoothDevice.BOND_BONDED
            val status = if (paired) "PAIRED" else "UNPAIRED"

            eventSink?.success(
                "DEVICE_FOUND|$status|${device.name}|${device.address}"
            )
        }

        override fun onScanFailed(errorCode: Int) {
            isScanning = false

            scanHandler.removeCallbacks(scanTimeoutTask)

            runOnUiThread {
                eventSink?.error(
                    "SCAN_FAILED",
                    "BLE scan failed",
                    errorCode
                )
            }
        }
    }

    private fun handleStartScan(result: MethodChannel.Result) {
        if (!requestPhoneState(result)) {
            return
        }
        val isScanStarted = scanForBluetoothDevices()
        result.success(isScanStarted) // Tell Flutter "OK!"
    }


    @SuppressLint("MissingPermission")
    private fun scanForBluetoothDevices(): Boolean {
        if (isScanning) return true

        val scanner = bluetoothAdapter?.bluetoothLeScanner ?: return false

        val heartRateUuid = ParcelUuid.fromString(
            "0000180d-0000-1000-8000-00805f9b34fb"
        )

        val filter = ScanFilter.Builder()
            .setServiceUuid(heartRateUuid)
            .build()

        val settings = ScanSettings.Builder()
            .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
            .build()

        scanner.startScan(
            listOf(filter),
            settings,
            scanCallback
        )

        isScanning = true

        scanHandler.postDelayed(scanTimeoutTask, SCAN_DURATION_MS)

        return true
    }

    private fun handleStopScan(result: MethodChannel.Result?) {
        try {
            stopBluetoothScan()
            result?.success(true)
        } catch (e: SecurityException) {
            result?.error("BLE_PERMISSION_DENIED", e.message, null)
        }
    }

    @SuppressLint("MissingPermission")
    private fun stopBluetoothScan() {
        scanHandler.removeCallbacks(scanTimeoutTask)

        if (!isScanning) return

        try {
            bluetoothAdapter?.bluetoothLeScanner?.stopScan(scanCallback)
        } finally {
            isScanning = false
        }
        eventSink?.success("SCAN_STOPPED")
    }

    private fun handleGetPairedDevices(result: MethodChannel.Result) {
        if (!requestPhoneState(result)) return
        val pairedDevices = getPairedDevices()
        result.success(pairedDevices)
    }

    @SuppressLint("MissingPermission")
    private fun getPairedDevices(): List<String> {
        return bluetoothAdapter?.bondedDevices?.map { it.name ?: "Unnamed Device" } ?: emptyList()
    }

    private fun requestPhoneState(result: MethodChannel.Result?): Boolean {
        if (!checkPermissions()) {
            requestBlePermissions()
            result?.error(
                "PERMISSION_REQUIRED",
                getPermissionsMissingMsg(),
                null
            )
            return false
        } else if (bluetoothAdapter == null) {
            result?.error(
                "BLUETOOTH_ADAPTER_UNAVAILABLE",
                "Bluetooth adapter unavailable",
                null
            )
            return false
        } else if (!bluetoothAdapter!!.isEnabled) {
            requestBluetoothOn()
            result?.error(
                "BLUETOOTH_DISABLED",
                "Turn on bluetooth",
                null
            )
            return false
        } else if (bluetoothAdapter!!.bluetoothLeScanner == null) {
            result?.error(
                "BLUETOOTH_SCANNER_UNAVAILABLE",
                "BLE scan failed: $ERROR_BLE_SCANNER_UNAVAILABLE",
                null
            )
            return false
        }
        return true
    }

    private fun checkPermissions(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Android 12+ needs these
            hasPermission(Manifest.permission.BLUETOOTH_SCAN) &&
                    hasPermission(Manifest.permission.BLUETOOTH_CONNECT)
        } else {
            // Older Androids need these
            hasPermission(Manifest.permission.ACCESS_FINE_LOCATION)
        }
    }

    private fun hasPermission(permission: String): Boolean {
        return checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    }

    private fun getPermissionsMissingMsg(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Android 12+ needs these
            "Turn on permissions: Settings → Apps → Pulse Monitor → Permissions → Nearby devices"
        } else {
            // Older Androids need these
            "Turn on permissions: Settings → Apps → Pulse Monitor → Permissions → Location"
        }
    }

    private fun requestBlePermissions() {
        val permissionsArr: Array<String>
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Android 12+ needs these
            permissionsArr = arrayOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT
            )
        } else {
            // Older Androids need these
            permissionsArr = arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION
            )
        }
        requestPermissions(
            permissionsArr, DialogCodes.REQUEST_BLUETOOTH_PERMISSIONS
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)

        if (requestCode == REQUEST_BLUETOOTH_PERMISSIONS) {
            if (checkPermissions()) {
                if (bluetoothAdapter?.isEnabled == false) {
                    requestBluetoothOn()
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun requestBluetoothOn() {
        val enableBtIntent = Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE)
        startActivityForResult(enableBtIntent, REQUEST_ENABLE_BLUETOOTH)
    }
}
