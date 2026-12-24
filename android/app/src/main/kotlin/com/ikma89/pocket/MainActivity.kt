package com.ikma89.pocket

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dirhami/icon")
            .setMethodCallHandler { call, result ->
                if (call.method == "setIcon") {
                    val name = call.arguments as? String ?: "symbol"
                    val aliases = mapOf(
                        "wallet" to ".IconWallet",
                        "symbol" to ".IconSymbol",
                        "coin" to ".IconCoin",
                        "wallet_circle" to ".IconWalletCircle"
                    )
                    val pm = packageManager
                    // enable chosen first
                    aliases[name]?.let {
                        pm.setComponentEnabledSetting(
                            ComponentName(this, packageName + it),
                            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                            PackageManager.DONT_KILL_APP
                        )
                    }
                    // disable others + main launcher entry
                    for ((key, alias) in aliases) {
                        if (key != name) {
                            pm.setComponentEnabledSetting(
                                ComponentName(this, packageName + alias),
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                PackageManager.DONT_KILL_APP
                            )
                        }
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
