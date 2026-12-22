package com.example.pulse_monitor

import DialogCodes.ERROR_BLE_SCANNER_UNAVAILABLE
import DialogCodes.REQUEST_BLUETOOTH_PERMISSIONS
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.os.Bundle
import com.example.pulse_monitor.battery.AppBatteryManager
import com.example.pulse_monitor.bluetooth.BluetoothPermissionManager
import com.example.pulse_monitor.bluetooth.BluetoothStateManager
import com.example.pulse_monitor.bluetooth.scan.BleScanner
import com.example.pulse_monitor.channel.ChannelCodes.BATTERY_METHOD_CHANNEL
import com.example.pulse_monitor.channel.ChannelCodes.BLE_EVENT_CHANNEL
import com.example.pulse_monitor.channel.ChannelCodes.BLE_METHOD_CHANNEL
import com.example.pulse_monitor.dagger.AppComponent
import com.example.pulse_monitor.dagger.DaggerAppComponent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import javax.inject.Inject

class MainActivity : FlutterActivity() {
    private lateinit var appComponent: AppComponent
    private var bluetoothAdapter: BluetoothAdapter? = null
    @Inject
    lateinit var bluetoothPermissionManager: BluetoothPermissionManager
    @Inject
    lateinit var batteryManager: AppBatteryManager
    @Inject
    lateinit var bluetoothStateManager: BluetoothStateManager
    @Inject
    lateinit var bleScanner: BleScanner

    fun getBluetoothAdapter(): BluetoothAdapter? {
        return bluetoothAdapter;
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        appComponent = DaggerAppComponent.builder().build()
        appComponent.inject(this)
        bleScanner.mainActivity = this
        super.onCreate(savedInstanceState)
        requestPhoneState(null)
    }

    override fun onDestroy() {
        bleScanner.onDestroy()
        bluetoothAdapter = null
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
                "getBatteryLevel" -> batteryManager.getBattery(this, result)
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLE_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startScan" -> bleScanner.handleStartScan(result)
                "stopScan" -> bleScanner.handleStopScan(result)
                "getPairedDevices" -> bleScanner.handleGetPairedDevices(result)
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLE_EVENT_CHANNEL
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    bleScanner.eventSink = events  // Save the "stream pipe" to send data
                    events.success(mapOf("type" to "ready"))
                }

                override fun onCancel(arguments: Any?) {
                    bleScanner.handleStopScan(null)
                    bleScanner.eventSink = null  // Close the pipe when done
                }
            }
        )
    }

    fun requestPhoneState(result: MethodChannel.Result?): Boolean {
        if (!bluetoothPermissionManager.checkPermissions(this)) {
            bluetoothPermissionManager.requestBlePermissions(this)
            result?.error(
                "PERMISSION_REQUIRED",
                bluetoothPermissionManager.getPermissionsMissingMsg(),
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
            bluetoothStateManager.requestBluetoothOn(this)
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

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)

        if (requestCode == REQUEST_BLUETOOTH_PERMISSIONS) {
            if (bluetoothPermissionManager.checkPermissions(this)) {
                if (bluetoothAdapter?.isEnabled == false) {
                    bluetoothStateManager.requestBluetoothOn(this)
                }
            }
        }
    }
}
