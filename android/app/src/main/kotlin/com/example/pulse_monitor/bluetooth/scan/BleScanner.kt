package com.example.pulse_monitor.bluetooth.scan

import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import com.example.pulse_monitor.MainActivity
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import javax.inject.Inject

class BleScanner internal constructor(
    private val scanTerminator: Handler,
) {
    lateinit var mainActivity: MainActivity
    var eventSink: EventChannel.EventSink? = null
    public var isScanning = false
        private set
    private val SCAN_DURATION_MS = 180_000L
    val scanTimeoutTask = Runnable { handleStopScan(null) }

    @Inject
    constructor() : this(Handler(Looper.getMainLooper()))

    fun onDestroy() {
        eventSink = null
        handleStopScan(null)
        scanTerminator.removeCallbacks(scanTimeoutTask)
    }

    // TODO tu przerwałem - write tests for the android part

    private val scanCallback = object : ScanCallback() {

        @SuppressLint("MissingPermission")
        override fun onScanResult(callbackType: Int, result: ScanResult) {
            val device = result.device

            val paired = device.bondState == BluetoothDevice.BOND_BONDED
            val status = if (paired) "PAIRED" else "UNPAIRED"

            eventSink?.success(
                "DEVICE_FOUND|$status|${device.name}|${device.address}"
            )
        }

        override fun onScanFailed(errorCode: Int) {
            isScanning = false

            scanTerminator.removeCallbacks(scanTimeoutTask)

            eventSink?.error(
                "SCAN_FAILED",
                "BLE scan failed",
                errorCode
            )
        }
    }

    fun handleStartScan(result: MethodChannel.Result) {
        if (!mainActivity.requestPhoneState(result)) {
            return
        }
        if (eventSink == null) {
            result.error(
                "NO_SCAN_LISTENER",
                "Subscribe to scan events first",
                null
            )
            return
        }
        val isScanStarted = try {
            scanForBluetoothDevices()
        } catch (e: Exception) {
            result.error("START_BLE_SCAN_FAILED", e.message, null)
            return
        }
        result.success(isScanStarted) // Tell Flutter "OK!"
    }


    @SuppressLint("MissingPermission")
    private fun scanForBluetoothDevices(): Boolean {
        if (isScanning) return true

        val scanner = mainActivity.getBluetoothAdapter()?.bluetoothLeScanner ?: return false

        val heartRateUuid = ParcelUuid.fromString(
            "0000180d-0000-1000-8000-00805f9b34fb"
        )

        val filter = ScanFilter.Builder()
            .setServiceUuid(heartRateUuid)
            .build()

        val settings = ScanSettings.Builder()
            .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
            .build()

        startWith { callback ->
            scanner.startScan(
                listOf(filter),
                settings,
                callback
            )
        }
        return true
    }

    fun startWith(startNativeScan: (ScanCallback) -> Unit) {
        isScanning = true
        scanTerminator.postDelayed(scanTimeoutTask, SCAN_DURATION_MS)
        try {
            startNativeScan(scanCallback)
        } catch (e: Exception) {
            isScanning = false;
            scanTerminator.removeCallbacks(scanTimeoutTask)
            throw e
        }
    }

    fun handleStopScan(result: MethodChannel.Result?) {
        try {
            stopBluetoothScan()
            result?.success(true)
        } catch (e: SecurityException) {
            result?.error("BLE_PERMISSION_DENIED", e.message, null)
        }
    }

    @SuppressLint("MissingPermission")
    private fun stopBluetoothScan() {
        scanTerminator.removeCallbacks(scanTimeoutTask)

        if (!isScanning) return

        try {
            mainActivity.getBluetoothAdapter()?.bluetoothLeScanner?.stopScan(scanCallback)
        } finally {
            isScanning = false
        }
        eventSink?.success("SCAN_STOPPED")
    }

    fun handleGetPairedDevices(result: MethodChannel.Result) {
        if (!mainActivity.requestPhoneState(result)) return
        val pairedDevices = getPairedDevices()
        result.success(pairedDevices)
    }

    @SuppressLint("MissingPermission")
    private fun getPairedDevices(): List<String> {
        return mainActivity.getBluetoothAdapter()?.bondedDevices?.map {
            it.name ?: "Unnamed Device"
        } ?: emptyList()
    }
}