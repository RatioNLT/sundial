#!/usr/bin/env bash
# 把 platform/android/ 的原生代码 + 签名配置打进 flutter create 生成的 android/ 工程。
# 幂等：可重复执行。
set -euo pipefail
cd "$(dirname "$0")/.."

[ -d android ] || { echo "android/ 不存在，先跑 flutter create"; exit 1; }

SRC=platform/android/app/src/main
DST=android/app/src/main

mkdir -p "$DST/kotlin/dev/sundial" "$DST/res/xml" "$DST/res/values"
cp "$SRC"/kotlin/dev/sundial/*.kt "$DST/kotlin/dev/sundial/"
cp "$SRC"/res/xml/sundial_accessibility_service.xml "$DST/res/xml/"

python3 - <<'PY'
import pathlib, re, sys

main = pathlib.Path('android/app/src/main')
manifest_p = main / 'AndroidManifest.xml'
s = manifest_p.read_text()

if 'xmlns:tools' not in s:
    s = s.replace(
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android"',
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    xmlns:tools="http://schemas.android.com/tools"',
        1)

if 'PACKAGE_USAGE_STATS' not in s:
    s = s.replace(
        '<application',
        '    <uses-permission android:name="android.permission.PACKAGE_USAGE_STATS"\n'
        '        tools:ignore="ProtectedPermissions" />\n\n    <application',
        1)

SERVICE = '''
        <service
            android:name=".SundialAccessibilityService"
            android:exported="true"
            android:label="@string/accessibility_service_label"
            android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE">
            <intent-filter>
                <action android:name="android.accessibilityservice.AccessibilityService" />
            </intent-filter>
            <meta-data
                android:name="android.accessibilityservice"
                android:resource="@xml/sundial_accessibility_service" />
        </service>
'''
if 'SundialAccessibilityService' not in s:
    s = s.replace('    </application>', SERVICE + '    </application>', 1)

manifest_p.write_text(s)

strings_p = main / 'res/values/strings.xml'
if strings_p.exists():
    t = strings_p.read_text()
    if 'accessibility_service_label' not in t:
        add = ('    <string name="accessibility_service_label">日晷 · 前台记录</string>\n'
               '    <string name="accessibility_service_description">仅记录当前前台应用的包名，'
               '用于统计时间去向；不读取屏幕内容与通知正文。</string>\n')
        strings_p.write_text(t.replace('</resources>', add + '</resources>'))
else:
    strings_p.write_text('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="accessibility_service_label">日晷 · 前台记录</string>
    <string name="accessibility_service_description">仅记录当前前台应用的包名，用于统计时间去向；不读取屏幕内容与通知正文。</string>
</resources>
''')

# ---------------- 签名配置 ----------------
# 有 android/key.properties 时用正式签名，否则回落到 debug 签名（本地开发不受影响）。
KTS_SIGNING = '''    signingConfigs {
        create("release") {
            // 脚本里 java{} 扩展会遮蔽 java.util，因此用顶部 import 的类名
            val keyProps = Properties()
            val keyPropsFile = rootProject.file("key.properties")
            if (keyPropsFile.exists()) {
                FileInputStream(keyPropsFile).use { keyProps.load(it) }
            }
            val sf = keyProps.getProperty("storeFile")
            if (sf != null) {
                storeFile = file(sf)
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

'''

GROOVY_SIGNING = '''    signingConfigs {
        release {
            def keyProps = new Properties()
            def keyPropsFile = rootProject.file('key.properties')
            if (keyPropsFile.exists()) {
                keyProps.load(new FileInputStream(keyPropsFile))
            }
            if (keyProps.getProperty('storeFile')) {
                storeFile file(keyProps['storeFile'])
                storePassword keyProps['storePassword']
                keyAlias keyProps['keyAlias']
                keyPassword keyProps['keyPassword']
            }
        }
    }

'''

def patch_gradle(path):
    src = path.read_text()
    if 'signingConfigs' in src and 'keyProperties' in src:
        return 'already'

    is_kts = path.suffix == '.kts'
    signing = KTS_SIGNING if is_kts else GROOVY_SIGNING

    if is_kts:
        if 'import java.util.Properties' not in src:
            src = ('import java.io.FileInputStream\n'
                   'import java.util.Properties\n\n') + src
        pattern = re.compile(r'^(\s*)signingConfig = signingConfigs\.getByName\("debug"\)', re.M)
        replace = ('\\1signingConfig = if (rootProject.file("key.properties").exists())\n'
                   '\\1    signingConfigs.getByName("release") else signingConfigs.getByName("debug")')
    else:
        pattern = re.compile(r'^(\s*)signingConfig signingConfigs\.debug', re.M)
        replace = ("\\1signingConfig rootProject.file('key.properties').exists()\n"
                   "\\1    ? signingConfigs.release : signingConfigs.debug")

    new, n = pattern.subn(replace, src, count=1)
    if n != 1:
        raise SystemExit(
            '!! 找不到 buildTypes.release 里的 debug 签名锚点，Gradle 模板可能变了：'
            f'{path}\n   请手动检查该文件。')

    if '    buildTypes {' not in new:
        raise SystemExit(f'!! {path} 中找不到 buildTypes 块')

    new = new.replace('    buildTypes {', signing + '    buildTypes {', 1)
    path.write_text(new)
    return 'patched'

gradle = None
for name in ('android/app/build.gradle.kts', 'android/app/build.gradle'):
    p = pathlib.Path(name)
    if p.exists():
        gradle = p
        break

if gradle is None:
    raise SystemExit('!! 找不到 android/app/build.gradle(.kts)')

print('gradle 签名配置:', patch_gradle(gradle), gradle)
PY

echo "android patch 完成（原生代码 + 签名配置）"
