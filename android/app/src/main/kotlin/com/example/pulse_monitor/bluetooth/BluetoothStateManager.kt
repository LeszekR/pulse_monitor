package com.example.pulse_monitor.bluetooth

import DialogCodes.REQUEST_ENABLE_BLUETOOTH
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.content.Intent
import com.example.pulse_monitor.MainActivity
import javax.inject.Inject

class BluetoothStateManager @Inject constructor() {

    @SuppressLint("MissingPermission")
    fun requestBluetoothOn(activity: MainActivity) {
        val enableBtIntent = Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE)
        activity.startActivityForResult(enableBtIntent, REQUEST_ENABLE_BLUETOOTH)
    }}