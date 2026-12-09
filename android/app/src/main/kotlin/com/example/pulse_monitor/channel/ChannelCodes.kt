package com.example.pulse_monitor.channel

object ChannelCodes {
    // For method calls (start/stop scan)
    const val BLE_METHOD_CHANNEL = "zarzur.pulsemonitor.ble_connection_channel"

    // For real-time device updates
    const val BLE_EVENT_CHANNEL = "zarzur.pulsemonitor.ble_scan_event_channel"

    const val BATTERY_METHOD_CHANNEL = "zarzur.pulsemonitor.battery_channel"
}