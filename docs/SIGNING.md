# 签名（Android release）

> 现状：v0.1.0-rc.1 尚未对外分发，此时换签名没有代价。
> **同一 applicationId 换了签名，旧安装必须卸载重装**（Android 不允许签名变更覆盖安装）。

私钥只在你自己的机器上生成，仓库和 CI 都只接触它的 base64 副本（存在 GitHub Secrets 里）。

## 1. 在 Alpine 里生成密钥

```sh
# Terms / proot-distro Alpine
apk add --no-cache openjdk17-jdk-headless

KEYSTORE=~/sundial-release.jks
ALIAS=sundial

read -rsp "给 keystore 设个密码（记住它）: " PW; echo

keytool -genkeypair -v \
  -keystore "$KEYSTORE" -alias "$ALIAS" \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -storepass "$PW" -keypass "$PW" \
  -dname "CN=Sundial, O=<你的名字>, C=CN"

# 这个 .b64 就是喂给 GitHub 的东西
base64 "$KEYSTORE" | tr -d '\n' > ~/sundial-release.jks.b64

# 记一下指纹，后面核对用
keytool -list -v -keystore "$KEYSTORE" -storepass "$PW" | grep SHA256
```

`-validity 10000` ≈ 27 年；Google Play 要求有效期至少到 2033 年，够用。

**备份**：`sundial-release.jks` + 密码 + 指纹，三样一起存密码管理器。私钥丢了就再也签不出能覆盖安装的同一个包。

## 2. 写进 GitHub Secrets

仓库 → Settings → Secrets and variables → Actions → New repository secret，四个：

| Name | 值 |
| --- | --- |
| `KEYSTORE_BASE64` | `sundial-release.jks.b64` 的**全部内容**（一行） |
| `KEYSTORE_PASSWORD` | 上面的 `$PW` |
| `KEY_ALIAS` | `sundial` |
| `KEY_PASSWORD` | 同上（keytool 里 store 与 key 同密码） |

Alpine 里装了 `gh` 且已登录的话，也可以一条命令搞定：

```sh
gh secret set KEYSTORE_BASE64 -R RatioNLT/sundial < ~/sundial-release.jks.b64
printf '%s' "$PW" | gh secret set KEYSTORE_PASSWORD -R RatioNLT/sundial
printf '%s' "$PW" | gh secret set KEY_PASSWORD -R RatioNLT/sundial
printf 'sundial' | gh secret set KEY_ALIAS -R RatioNLT/sundial
```

## 3. CI 会怎么用

`Build` workflow 的「写入签名密钥」步骤把 base64 解成 `android/app/sundial-release.jks`，并生成 `android/key.properties`（已在 `.gitignore` 里）；`tool/patch_android.sh` 把 Gradle 的 release 签名指向它。

- 有 `key.properties` → release 包用**你的正式签名**
- 没有 → 回落到 debug 签名，并在日志里打 `::warning::`（本地开发/未配置时仍可出测试包）

构建完的「校验签名」步骤会用 `apksigner verify --print-certs` 打印证书指纹，和你第 1 步 `keytool -list` 的 SHA256 对得上就说明签的是你的 key。

## 4. 以后要再轮换

- 之前没上架过：直接换，卸载重装即可。
- 已上架 Google Play：**不要**在本地换 key。用 Play 控制台的 App Signing key upgrade（上传新密钥的 `.pem`），上传密钥（upload key）可以随时在控制台重置。
- 已通过其他渠道分发：新 key 意味着新包要重新分发，老用户需要卸载。

## 5. 安全边界

- 私钥文件、`key.properties` 都不进仓库（`.gitignore` 已含 `*.jks`、`*.keystore`、`android/key.properties`）。
- Secrets 只在 workflow 里以环境变量出现；本仓库的 workflow 不 echo 密码。
- Fork 的 PR 拿不到 secrets（GitHub 默认行为），因此外部 PR 不会拿到签名能力。
