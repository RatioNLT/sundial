package dev.sundial

/** 无障碍服务（L2）与桥之间共享的最小状态。 */
object AccessibilityTracker {
    @Volatile
    var running: Boolean = false

    @Volatile
    var currentPackage: String? = null
}
