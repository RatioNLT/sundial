# 日晷 · Sundial

> 固定作息 × 灵活任务的周时间轴 —— 让时间**看得见**地流走。

一款面向学生的个人时间管理应用：**固定事件**（睡眠、三餐、上课）按周循环占位，**灵活任务**（作业、复习）放在待办池里拖进时间轴，一条「时间流逝线」把已经过去的时间压暗。

Flutter 单代码库，响应式适配手机 / 平板；桌面端延后。

- 版本：`v0.1.0-rc.1`
- 许可：[GPL-3.0](LICENSE)

---

## 现在能做什么

| 模块 | 状态 |
| --- | --- |
| 双列 / 多列时间轴（列数不写死，假期可扩） | ✅ |
| 时间流逝线（线上方虚化） | ✅ |
| 待办池拖放排期 + 手机「点选落位」 | ✅ |
| 固定事件按周循环、跨天（睡眠 23:30→07:00）自动分段 | ✅ |
| 三套主题：浅色 / 深色 / OLED 纯黑 `#000000` | ✅ |
| 倒计时：假期剩余 + 今日剩余可支配，6 种单位 | ✅ |
| Markdown 待办（单个 `.md`，勾选 + 纯文本编辑） | ✅ |
| 数据导出 JSON | ✅ |
| 前台应用监测（Android） | ✅ UsageStats 采集 + 无障碍服务 + Raw JSON 导出（随 CI 编译，运行待真机验证）|

<!-- 截图占位：替换为实际截图后删除本注释
![手机端](docs/shot-phone.png)
![平板端](docs/shot-tablet.png)
-->

---

## 跑起来

### 最快：GitHub Codespaces（推荐，自带 Flutter + Android SDK）

1. 推到 GitHub，仓库页 → **Code → Codespaces → Create codespace**
2. 等 `tool/bootstrap.sh` 自动跑完（生成 android/ web/ 工程、拉依赖、analyze、逻辑自检）
3. 出包：

```bash
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk
flutter build web --release        # build/web
flutter run -d web-server --web-port 8080   # 端口 8080 会自动转发预览
```

`app-release.apk` 下载到手机装即可。第一次 Gradle 构建约 5–10 分钟。

**签名**：配好 `KEYSTORE_BASE64` / `KEYSTORE_PASSWORD` / `KEY_ALIAS` / `KEY_PASSWORD` 四个 secret 后，CI 自动改用你的正式签名，并在构建日志里打印证书指纹；没配则回落到 debug 签名（仅供测试）。详见 [docs/SIGNING.md](docs/SIGNING.md)。

### 本地

```bash
flutter pub get
flutter run -d chrome              # 或 -d <设备 id>
flutter analyze && flutter test
```

需要 Flutter 3.9+ / Dart 3.9+。iOS 未适配。

> ⚠️ **x86_64 才可构建**：Flutter 未提供 Linux arm64 版 SDK，Android SDK 的 `aapt2` 也只有 x64。在 arm64 手机（Termux/proot）里只能跑 `dart tool/logic_check.dart` 做逻辑自检，不能编译。

## 界面逻辑

```
┌───────────────────────────────────────────────┐
│ 日晷   假期剩余 12 天 6 时 │ 今日剩余 5 时 20 分  │  ← 倒计时条（点单位切换）
├───────────────────────────────────────────────┤
│      周六 12/06        周日 12/07             │
│ 08 ─  ▓▓▓▓ 自习 ▓▓▓        ░░░ 待排 ░░░       │ ← 上方虚化 = 已过去
│ 09 ─  ▓▓▓▓▓▓▓▓▓▓▓▓         ▓▓ 数学作业 ▓▓    │
│ ┄┄┄┄ 时间流逝线 ┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄    │
│ 12 ─  ░ 午饭 ░            ░ 午饭 ░            │
└───────────────────────────────────────────────┘
```

- **手机（竖屏）**：默认双列时间轴；点右下「排期」拉起底部待办抽屉 → 点任务 → 再点时间轴空白落位（也可长按拖）。
- **平板（横屏 ≥ 880px）**：左侧时间轴 + 右侧常驻待办池，支持直接拖拽。
- **时间轴列数**：设置 → 显示列数（1–14），配合「起始日期」可切换周末 / 寒暑假整周。

---

## 数据与文件

| 内容 | 位置 |
| --- | --- |
| 日程（固定事件 / 任务 / 排期）| `shared_preferences` → `sundial.schedule.v1` |
| 设置（主题 / 单位 / 列数 / 假期结束日）| `shared_preferences` → `sundial.settings.v1` |
| 待办 | 应用沙盒 `todo.md` 单文件（Web 端降级到 `localStorage`） |
| 前台应用原始记录 | 现查现导（`queryEvents`），不落盘；导出走剪贴板 |

所有数据本地，无账号、无网络请求。

---

## 目录

```
lib/
  main.dart              入口
  model.dart             数据模型 + 时间计算（固定事件分段、空闲分钟、分栏布局）
  store.dart             持久化 + 全局状态（ChangeNotifier）
  theme.dart             三套主题与块配色
  ui/
    home.dart            响应式外壳（手机 / 平板两套布局）
    timeline.dart        时间轴：网格、时间块、流逝线、拖放落位
    pool.dart            待办池、任务卡、新建/编辑对话框
    countdown.dart       倒计时条 + 单位切换
    events.dart          固定事件管理
    todo.dart            Markdown 待办（渲染 / 勾选 / 纯文本）
    settings.dart        设置页
docs/
  ANDROID_MONITOR.md     前台应用监测的权限方案与实现说明
  SIGNING.md             正式签名：生成密钥、配置 Secrets、轮换
  SIGNING_STATUS.md      签名交接备忘：当前状态、口令位置、踩过的坑
tool/
  bootstrap.sh           Codespaces 一键初始化
  logic_check.dart       纯 Dart 逻辑自检
```

---

## 路线图

- [x] 前台应用监测 L1（UsageStatsManager）+ L2 服务骨架
- [ ] 监测数据回填到时间轴（按小时叠加「实际使用」）
- [ ] 固定事件拖拽改时间、块边缘拉伸改时长
- [ ] 时间轴缩放（每小时高度可调）、「跳到当前时间」
- [ ] 统计页：预估 vs 实际、看板热力
- [ ] 桌面端（macOS / Windows）
- [ ] 数据备份 / 恢复（导出 JSON 的导入侧）

---

## 开发

```bash
dart tool/logic_check.dart   # 纯 Dart 逻辑自检，28 项断言，不依赖 Flutter
flutter analyze              # 静态检查
flutter test                 # widget / 单元测试
```

提交前请保持 `flutter analyze` 无 issue。代码风格遵循 `flutter_lints`。

## 许可证

GPL-3.0-or-later。见 [LICENSE](LICENSE)。
