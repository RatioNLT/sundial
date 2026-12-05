package dev.sundial

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * 前台应用监测的原生侧（L1：UsageStatsManager）。
 *
 * 只读「哪个包在前台、从何时到何时」，不采集屏幕内容、输入或通知正文。
 * 数据仅本地持有，由用户在界面上显式导出。
 */
object UsageBridge {
    private const val CHANNEL = "dev.sundial/usage"

    fun register(messenger: BinaryMessenger, context: Context) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "hasPermission" -> result.success(hasUsageAccess(context))

                    "activeTier" -> result.success(
                        when {
                            hasUsageAccess(context) -> "usage_stats"
                            AccessibilityTracker.running -> "accessibility"
                            else -> "none"
                        }
                    )

                    "openUsageAccessSettings" -> {
                        openUsageAccessSettings(context)
                        result.success(null)
                    }

                    "queryUsage" -> {
                        val from = call.argument<Long>("from") ?: 0L
                        val to = call.argument<Long>("to") ?: System.currentTimeMillis()
                        result.success(queryUsage(context, from, to))
                    }

                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("usage_error", e.message ?: e.javaClass.simpleName, null)
            }
        }
    }

    private fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
            ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun openUsageAccessSettings(context: Context) {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    /** 用 queryEvents 还原前台区间；未闭合的区间收到「现在」。 */
    private fun queryUsage(context: Context, from: Long, to: Long): String {
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = usm.queryEvents(from, to)
        val openStarts = HashMap<String, Long>()
        val out = JSONArray()
        val event = UsageEvents.Event()

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            when (event.eventType) {
                // 值 1，API 29 起更名为 ACTIVITY_RESUMED
                UsageEvents.Event.ACTIVITY_RESUMED -> openStarts[pkg] = event.timeStamp

                UsageEvents.Event.ACTIVITY_PAUSED -> {
                    val start = openStarts.remove(pkg) ?: continue
                    if (event.timeStamp > start) {
                        out.put(rangeJson(context, pkg, start, event.timeStamp))
                    }
                }
            }
        }

        val now = minOf(System.currentTimeMillis(), to)
        for ((pkg, start) in openStarts) {
            if (now > start) out.put(rangeJson(context, pkg, start, now))
        }
        return out.toString()
    }

    private fun rangeJson(context: Context, pkg: String, start: Long, end: Long): JSONObject {
        return JSONObject().apply {
            put("package", pkg)
            put("label", labelOf(context, pkg))
            put("start", start)
            put("end", end)
        }
    }

    private fun labelOf(context: Context, pkg: String): String {
        return try {
            val pm = context.packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (e: Exception) {
            pkg
        }
    }
}
