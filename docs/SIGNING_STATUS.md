# 签名状态（给分叉后的自己）

> 写于 2026-12-06。这份文件是**交接备忘**，不是教程；操作步骤在 [SIGNING.md](SIGNING.md)。
> 结论先说：**Android release 正式签名已经跑通并验证过**，不要再重新生成密钥。

## 一句话现状

CI 构建出的 `app-release.apk` 用仓库 `RatioNLT/sundial` 的 GitHub Secrets 里的 keystore 签名，`apksigner verify` 通过，指纹与用户 keytool 输出一致。

| 项 | 值 |
| --- | --- |
| 仓库 | `RatioNLT/sundial` |
| 验证通过的 run | `47596395750`（workflow `Build`，push 触发） |
| 签名方案 | v2（`apksigner verify` 输出 `V2 Signer`） |
| 证书 SHA-256 | `D4:85:AC:F6:0D:23:89:B9:45:C7:D6:C5:22:DD:90:1C:46:2F:68:A8:72:E0:5D:2E:5D:6E:41:E3:54:1D:4A:0A`<br>`d485acf60d2389b945c7d6c522dd901c462f68a872e05d2e5d6e41e3541d4a0a`（apksigner 输出，同值） |
| alias | `sundial` |
| 算法 / 有效期 | RSA 4096 / 10000 天 |
| keystore 所在 | 用户自己的 **Alpine** 里：`/root/sundial-release.jks`（不在我这台手机，不可直接读取） |

**口令不进仓库、不进 CI 输出**；它只存在于 GitHub Secrets 和用户手上。要重填 secret 时向用户要，不要自己生成新 key 去"覆盖"，那会让已安装用户无法覆盖安装。

## 已经做掉的事（别再重做）

1. 用户在 Alpine 交互式生成 key（私钥在用户侧）。
2. 4 个 Secrets 已写入（2026-12-05 16:13 UTC，由 DSH 用 `gh secret set` 写入）：
   `KEYSTORE_BASE64` / `KEYSTORE_PASSWORD` / `KEY_PASSWORD` / `KEY_ALIAS=sundial`。
3. `tool/patch_android.sh` 会把 Gradle 的 release 签名指到 `android/key.properties`。
4. `.github/workflows/build.yml` 有「写入签名密钥」和「校验签名」两步。
5. `.gitignore` 已排除 `*.jks` / `*.keystore` / `android/key.properties`。
6. 首次签名构建失败一次（Kotlin DSL 报错），已修复并通过 —— 见下表。

## 修过的坑（踩过就别再踩）

| 现象 | 根因 | 修法（已在仓库） |
| --- | --- | --- |
| Kotlin DSL `Unresolved reference 'util'` / `'io'` | Flutter 生成的 `build.gradle.kts` 里 `java {}` 块会遮蔽 `java.util`；脚本里全限定名解析失败 | `patch_android.sh` 在 kts 顶部注入 `import java.io.FileInputStream` / `import java.util.Properties` |
| 指纹"对不上" | 大小写、冒号有无不同 | apksigner 输出小写无冒号，keytool 输出大写带冒号，**同一串**，比较前先归一 |
| 潜在 `keystore password was incorrect` | `echo "$PW"` 会多一个换行 | 一律 `printf '%s' "$PW"` |
| base64 混入换行导致解码坏文件 | Alpine busybox `base64` 无 `-w0` | `base64 x.jks \| tr -d '\n'` |

## 当前 workflow 行为（改之前先读）

- 有 `android/key.properties`（即配置了 Secrets）→ 正式签名，校验步骤打印指纹并 echo `✅ 正式签名校验通过`。
- 没有 → 回落到 debug 签名，并打 `::warning::`，**不会**让构建失败。所以"构建绿"不等于"正式签名"，要确认日志里有那行 ✅。
- 缺 secret 的组合：只要 `KEYSTORE_BASE64` 有值但其余为空 → 该步骤 `::error::` 并失败（刻意的，防止半配置）。

## 必须提醒用户的事

- **换签名后必须先卸载旧安装**，否则 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`。v0.1.0-rc.1 早期用 debug 签名，用户手机上若装过，要卸载再装新包。
- 用户已经**明确接受**"口令出现在私密对话里"这个事实，不要再为这件事劝用户重做密钥、也不要再警告一遍。只有当真的意外泄露（仓库公开、日志明文、推送到公开仓库）才提醒换 key。
- 私钥只存在用户的 Alpine 里。如果用户重装 Alpine / 清 rootfs，**先确认备份了 `.jks` + 口令 + 指纹**。

## 以后要动签名时

- 只是换成另一把 key（还没上架过 Play）：`SIGNING.md` 第 4 节 + 用户重新跑一遍生成与填 secret，然后重跑 `Build`（网页 Run workflow 或 `gh workflow run Build -R RatioNLT/sundial`），核对指纹。
- 已上架 Google Play：**不要**在本地换 key，走上传密钥（upload key）重置 / App Signing key upgrade，走控制台流程。
- 加新 secret（例如将来独立 `KEY_ALIAS` 变更）→ 记得改 `.github/workflows/build.yml` 的完整性检查那段，否则旧的校验逻辑可能放行半配置。
