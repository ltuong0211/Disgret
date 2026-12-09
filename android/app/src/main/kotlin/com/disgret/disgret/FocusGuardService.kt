package com.disgret.disgret

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.view.accessibility.AccessibilityEvent

object FocusPrefs {
    const val NAME = "disgret_focus"
    const val ACTIVE = "active"
    const val PACKAGES = "packages"
    const val ENDS_AT = "ends_at"
    const val ALLOW_UNTIL = "allow_until"
}

/**
 * Chỉ đọc tên gói của cửa sổ đang mở. Nếu đang Focus và app nằm trong danh sách chặn,
 * đưa DisGret lên trước để hiện khoảng dừng 10 giây. Ngoài giờ Focus không làm gì.
 */
class FocusGuardService : AccessibilityService() {
    private var lastPkg: String? = null
    private var lastAt = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName) return
        val prefs = getSharedPreferences(FocusPrefs.NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(FocusPrefs.ACTIVE, false)) return
        val now = System.currentTimeMillis()
        val endsAt = prefs.getLong(FocusPrefs.ENDS_AT, 0)
        if (endsAt in 1 until now) return
        if (now < prefs.getLong(FocusPrefs.ALLOW_UNTIL, 0)) return
        val blocked = prefs.getStringSet(FocusPrefs.PACKAGES, emptySet()) ?: emptySet()
        if (pkg !in blocked) return
        // Tránh bật liên tục khi app phát nhiều sự kiện liền nhau.
        if (pkg == lastPkg && now - lastAt < 3000) return
        lastPkg = pkg
        lastAt = now
        val i = Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            .putExtra(MainActivity.EXTRA_PAUSE, pkg)
        startActivity(i)
    }

    override fun onInterrupt() {}
}
