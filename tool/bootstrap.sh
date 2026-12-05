#!/usr/bin/env bash
# Codespaces / 任意 x86_64 Linux：补齐平台工程 + 拉依赖 + 静态检查
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== flutter"
flutter --version

# 首次进来：android/ web/ 还没有，用 flutter create 生成（不会覆盖已有 lib/）
if [ ! -d android ] || [ ! -d web ]; then
  echo "== 生成平台工程 (android, web)"
  flutter create --project-name sundial --org dev --platforms=android,web .
  # create 生成的示例测试引用了不存在的 MyApp，删掉
  [ -f test/widget_test.dart ] && rm -f test/widget_test.dart || true
fi

echo "== 注入原生监测代码"
bash tool/patch_android.sh

echo "== pub get"
flutter pub get

echo "== analyze"
flutter analyze || true

echo "== 逻辑自检"
dart tool/logic_check.dart

cat <<'HINT'

下一步：
  flutter build web --release      # 产物 build/web，可 flutter run -d web-server --web-port 8080
  flutter build apk --release      # 产物 build/app/outputs/flutter-apk/app-release.apk
HINT
