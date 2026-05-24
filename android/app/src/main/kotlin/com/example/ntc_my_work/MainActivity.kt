package com.example.ntc_my_work

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.CellInfoLte
import android.telephony.CellInfoWcdma
import android.telephony.TelephonyManager
import androidx.annotation.NonNull
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.ntc.mywork/telephony"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getHardwareTelemetry") {
                try {
                    val data = getTelemetryData()
                    result.success(data)
                } catch (e: Exception) {
                    // This catches any severe emulator hardware crashes 
                    result.error("HARDWARE_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getTelemetryData(): Map<String, Any> {
        // 1. Safe Permission Check
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
            return mapOf("error" to "LOCATION_PERMISSION_DENIED")
        }

        // 2. Safe Hardware Check (Protects against Emulators without Radios)
        val telephonyManager = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        if (telephonyManager == null) {
            return mapOf("error" to "TELEPHONY_NOT_SUPPORTED_ON_DEVICE")
        }
        
        val carrierName = telephonyManager.networkOperatorName ?: "Unknown Carrier"
        
        var dbm = -120
        var cid = "Unknown Tower"
        var tac = "Unknown Grid"
        var networkType = "Searching..."

        // 3. Catch ALL exceptions when interrogating the radio
        try {
            val allCellInfo = telephonyManager.allCellInfo
            if (allCellInfo != null && allCellInfo.isNotEmpty()) {
                val cellInfo = allCellInfo[0]

                if (cellInfo is CellInfoLte) {
                    networkType = "4G LTE"
                    dbm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        cellInfo.cellSignalStrength.rsrp
                    } else {
                        cellInfo.cellSignalStrength.dbm
                    }
                    cid = cellInfo.cellIdentity.ci.toString()
                    tac = cellInfo.cellIdentity.tac.toString()
                } else if (cellInfo is CellInfoWcdma) {
                    networkType = "3G HSPA+"
                    dbm = cellInfo.cellSignalStrength.dbm
                    cid = cellInfo.cellIdentity.cid.toString()
                    tac = cellInfo.cellIdentity.lac.toString()
                }
            }
        } catch (e: Exception) {
            return mapOf("error" to "EXCEPTION_READING_RADIO: ${e.message}")
        }

        return mapOf(
            "carrier" to carrierName,
            "dbm" to dbm,
            "tower_id" to cid,
            "grid_id" to tac,
            "network_type" to networkType
        )
    }
}