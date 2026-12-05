package dev.sundial

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent

/**
 * L2 方案：实时记录当前前台包名。
 *
 * 默认不采集窗口文字/通知内容，只关心包名与窗口切换时间点。
 * 需要用户在「设置 → 无障碍」里手动开启；关掉即停止。
 */
class SundialAccessibilityService : AccessibilityService() {

    override fun onServiceConnected() {
        super.onServiceConnected()
        AccessibilityTracker.running = true
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        AccessibilityTracker.currentPackage = event.packageName?.toString()
    }

    override fun onInterrupt() {
        AccessibilityTracker.running = false
        AccessibilityTracker.currentPackage = null
    }

    override fun onDestroy() {
        AccessibilityTracker.running = false
        super.onDestroy()
    }
}
