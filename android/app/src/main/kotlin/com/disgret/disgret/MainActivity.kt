package com.disgret.disgret

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingPause: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingPause = intent?.getStringExtra(EXTRA_PAUSE)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "disgret/native")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "setFocus" -> {
                    val prefs = getSharedPreferences(FocusPrefs.NAME, Context.MODE_PRIVATE)
                    @Suppress("UNCHECKED_CAST")
                    val pkgs = (call.argument<List<String>>("packages") ?: emptyList()).toSet()
                    prefs.edit()
                        .putBoolean(FocusPrefs.ACTIVE, call.argument<Boolean>("active") ?: false)
                        .putStringSet(FocusPrefs.PACKAGES, pkgs)
                        .putLong(FocusPrefs.ENDS_AT, (call.argument<Number>("endsAt") ?: 0).toLong())
                        .putLong(FocusPrefs.ALLOW_UNTIL, (call.argument<Number>("allowUntil") ?: 0).toLong())
                        .apply()
                    result.success(null)
                }
                "accessibilityEnabled" -> result.success(isServiceEnabled())
                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success(null)
                }
                "openApp" -> {
                    val pkg = call.argument<String>("package")
                    val launch = pkg?.let { packageManager.getLaunchIntentForPackage(it) }
                    if (launch != null) startActivity(launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success(launch != null)
                }
                "initialPause" -> {
                    result.success(pendingPause)
                    pendingPause = null
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val pkg = intent.getStringExtra(EXTRA_PAUSE) ?: return
        channel?.invokeMethod("pause", pkg) ?: run { pendingPause = pkg }
    }

    private fun isServiceEnabled(): Boolean {
        val want = ComponentName(this, FocusGuardService::class.java).flattenToString()
        val enabled = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: return false
        return enabled.split(':').any { it.equals(want, ignoreCase = true) }
    }

    companion object {
        const val EXTRA_PAUSE = "disgret.pause"
    }
}
