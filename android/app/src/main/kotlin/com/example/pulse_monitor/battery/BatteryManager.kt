package com.example.pulse_monitor.battery

import android.app.Activity
import android.content.Context.BATTERY_SERVICE
import android.os.BatteryManager
import io.flutter.plugin.common.MethodChannel
import javax.inject.Inject

class AppBatteryManager @Inject constructor() {

    fun getBattery(activity: Activity, result: MethodChannel.Result) {
        val batteryLevel = getBatteryLevel(activity)

        if (batteryLevel != -1) {
            result.success(batteryLevel)
        } else {
            result.error("UNAVAILABLE", "Battery level not available.", null)
        }
    }

    private fun getBatteryLevel(activity: Activity): Int {
        val batteryManager = activity.getSystemService(BATTERY_SERVICE) as BatteryManager
        val batteryLevel = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        return if (batteryLevel in 1..100) batteryLevel else -1;
    }
}