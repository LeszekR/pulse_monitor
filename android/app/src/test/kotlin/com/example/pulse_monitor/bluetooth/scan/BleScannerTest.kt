package com.example.pulse_monitor.bluetooth.scan

import android.bluetooth.le.ScanCallback
import android.os.Handler
import android.os.Looper
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.LooperMode

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@LooperMode(LooperMode.Mode.PAUSED)
class BleScannerTest {
    @Test
    fun immediateScanFailureClearsStateAndCancelsTimeout() {
        val handler = Handler(Looper.getMainLooper())
        val scanner = BleScanner(handler)

        scanner.startWith { callback ->
            // The fake is now inside the native start call.
            assertTrue(scanner.isScanning)
            assertTrue(handler.hasCallbacks(scanner.scanTimeoutTask))

            callback.onScanFailed(ScanCallback.SCAN_FAILED_INTERNAL_ERROR)
        }

        assertFalse(scanner.isScanning)
        assertFalse(handler.hasCallbacks(scanner.scanTimeoutTask))
    }
}