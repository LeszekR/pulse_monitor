package com.zarzur.pulse_monitor.dagger

import com.zarzur.pulse_monitor.MainActivity
import dagger.Component

@Component
interface AppComponent {
    fun inject(mainActivity: MainActivity)
}