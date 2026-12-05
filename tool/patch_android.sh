#!/usr/bin/env bash
# 把 platform/android/ 里的原生代码与清单改动打进了 flutter create 生成的 android/ 工程。
# 幂等：重复执行不会重复插入。
set -euo pipefail
cd "$(dirname "$0")/.."

[ -d android ] || { echo "android/ 不存在，先跑 flutter create"; exit 1; }

SRC=platform/android/app/src/main
DST=android/app/src/main

mkdir -p "$DST/kotlin/dev/sundial" "$DST/res/xml" "$DST/res/values"
cp "$SRC"/kotlin/dev/sundial/*.kt "$DST/kotlin/dev/sundial/"
cp "$SRC"/res/xml/sundial_accessibility_service.xml "$DST/res/xml/"

python3 - <<'PY'
import pathlib, re

main = pathlib.Path('android/app/src/main')
manifest_p = main / 'AndroidManifest.xml'
s = manifest_p.read_text()

if 'xmlns:tools' not in s:
    s = s.replace(
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android"',
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android"\n    xmlns:tools="http://schemas.android.com/tools"',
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
               '    <string name="accessibility_service_description">仅记录当前前台应用的包名，用于统计时间去向；不读取屏幕内容与通知正文。</string>\n')
        t = t.replace('</resources>', add + '</resources>')
        strings_p.write_text(t)
else:
    strings_p.write_text('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="accessibility_service_label">日晷 · 前台记录</string>
    <string name="accessibility_service_description">仅记录当前前台应用的包名，用于统计时间去向；不读取屏幕内容与通知正文。</string>
</resources>
''')

print('android patch ok')
PY

echo "原生监测代码已注入 android/"
