package com.example.pulse_monitor.dagger

import com.example.pulse_monitor.MainActivity
import com.example.pulse_monitor.bluetooth.BluetoothPermissionManager
import dagger.Component

@Component
interface AppComponent {
    fun inject(mainActivity: MainActivity)
}