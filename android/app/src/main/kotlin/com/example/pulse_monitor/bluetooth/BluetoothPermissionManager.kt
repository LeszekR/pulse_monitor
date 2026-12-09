package com.example.pulse_monitor.bluetooth

import DialogCodes
import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat.requestPermissions
import javax.inject.Inject

class BluetoothPermissionManager @Inject constructor() {
    fun requestBlePermissions(activity: Activity) {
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
        requestPermissions(activity, permissionsArr, DialogCodes.REQUEST_BLUETOOTH_PERMISSIONS)
    }

    fun checkPermissions(activity: Activity): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Android 12+ needs these
            hasPermission(activity, Manifest.permission.BLUETOOTH_SCAN) &&
                    hasPermission(activity, Manifest.permission.BLUETOOTH_CONNECT)
        } else {
            // Older Androids need these
            hasPermission(activity, Manifest.permission.ACCESS_FINE_LOCATION)
        }
    }

    private fun hasPermission(activity: Activity, permission: String): Boolean {
        return activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    }

    fun getPermissionsMissingMsg(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Android 12+ needs these
            "Turn on permissions: Settings → Apps → Pulse Monitor → Permissions → Nearby devices"
        } else {
            // Older Androids need these
            "Turn on permissions: Settings → Apps → Pulse Monitor → Permissions → Location"
        }
    }
}