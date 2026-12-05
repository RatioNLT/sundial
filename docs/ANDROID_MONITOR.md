# 前台应用监测（Android 专属）

> 目标：静默记录「哪个 App 在前台、从几点到几点」，产出可直接导出的 Raw JSON。
> 原则：**本地采集、不上传、可一键停用**；权限按代价从低到高降级，用户自己选。

## 四级权限方案

| 级别 | 方案 | 能拿到什么 | 代价 | 适合 |
| --- | --- | --- | --- | --- |
| L1 | `UsageStatsManager.queryEvents` | 前台切换事件（`ACTIVITY_RESUMED` / `ACTIVITY_PAUSED`），可还原区间 | 一次性授权「使用情况访问」，无悬浮窗、无服务常驻 | 默认方案，覆盖 99% 统计需求 |
| L2 | `AccessibilityService` | 实时前台包名 + 窗口标题 + 通知 | 需开无障碍，用户心理门槛高；可实时 | 需要「此刻在干嘛」实时流 |
| L3 | Shizuku（`am` / `UsageStats` 提升权限） | 同 L1，可绕过部分 ROM 的授权入口限制 | 需装 Shizuku 并配对 | 国产 ROM 授权入口被藏 |
| L4 | Root（`su` 只读 dumpsys） | 同 L1 + 更细粒度 | 需 Root | 极客 |

MVP 先做 L1，L2 保留服务骨架，L3/L4 只在文档中标注，不阻塞发布。

## 数据格式（Raw JSON）

```json
{
  "app": "sundial",
  "kind": "foreground_usage",
  "generatedAt": "2026-12-06T09:30:00+08:00",
  "range": { "from": "...", "to": "..." },
  "samples": [
    { "package": "com.tencent.mm", "label": "微信",
      "start": "2026-12-06T09:01:12+08:00", "end": "2026-12-06T09:04:40+08:00", "seconds": 208 }
  ]
}
```

- 原始区间不做聚合，seconds 只是便利字段；跨天区间由消费方自行切分。
- 不采集内容（输入、截图、通知正文），只有包名与时间。
- 导出走系统分享 / 复制到剪贴板，由用户决定去向。

## 实现清单

- [x] `lib/usage/usage_monitor.dart` — Dart 侧桥接（MethodChannel `dev.sundial/usage`）
- [x] `android/.../UsageBridge.kt` — L1 查询 + 权限检查 + 跳转设置页
- [x] `android/.../SundialAccessibilityService.kt` — L2 事件流（可选开关）
- [x] 设置页里的「应用监测」入口、授权引导与 24h 统计
- [ ] 每日聚合视图（按小时堆叠，叠加到时间轴）

## 已知限制

- `queryEvents` 在部分 ROM 上会话粒度较粗，需用 `queryUsageStats` 的 `totalTimeInForeground` 校验。
- 无障碍服务在系统杀后台时会被关掉，需要引导用户加白名单。
- 未在真机验证过：Kotlin 通过 GitHub Actions 编译通过，但运行时行为（各家 ROM 差异）仍需真机确认。

## 隐私

- 数据只写应用私有目录，随「导出 JSON」显式导出。
- 不申请网络权限用于上传（应用本身不需要网络）。

---

参考：[UsageStatsManager](https://developer.android.com/reference/android/app/usage/UsageStatsManager)、[AccessibilityService](https://developer.android.com/reference/android/accessibilityservice/AccessibilityService)、[Shizuku](https://shizuku.rikka.app/)
