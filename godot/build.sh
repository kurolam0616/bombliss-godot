#!/usr/bin/env bash
# 1010! Bombliss 3D (Godot 4.7) — 一鍵匯出四個平台
#   Linux x86_64 | Windows x64 | Linux arm64 | Android arm64-v8a (signed release)
# 用法： ./build.sh          全部
#        ./build.sh linux    單一（linux|windows|arm64|android）
set -euo pipefail

GODOT=${GODOT:-/opt/godot/Godot_v4.7-stable_linux.x86_64}
JDK=${JDK:-/workspace/.ekko-tmp/apk/jdk/jdk-17.0.21.1+2}
RAW_BT=${ANDROID_BUILD_TOOLS:-/home/agent/.hermes/tools/android-sdk/build-tools}

cd "$(dirname "$0")"
PROJ_DIR="$(pwd)"
mkdir -p build/linux build/windows build/linux-arm64 build/android build/keys

export JAVA_HOME="$JDK"
export PATH="$JDK/bin:$PATH"

# 1. Generate release keystore if missing
if [ ! -f build/keys/bombliss-release.keystore ]; then
  echo "== 產生 release keystore =="
  "$JDK/bin/keytool" -keyalg RSA -genkeypair -v \
    -keystore build/keys/bombliss-release.keystore -alias bombliss -keyalg RSA -keysize 2048 \
    -validity 10000 -storepass bombliss1234 -keypass bombliss1234 \
    -dname "CN=Kurolam, OU=Games, O=Kurolam, L=HongKong, S=HK, C=HK" >/dev/null 2>&1
fi

# 2. Prepare structured Android SDK wrapper (handles flat build-tools dir + adb stub)
SDK_DIR="$PROJ_DIR/build/android-sdk"
if [ -d "$RAW_BT" ]; then
  mkdir -p "$SDK_DIR/build-tools" "$SDK_DIR/platform-tools" "$SDK_DIR/platforms/android-34"
  if [ ! -e "$SDK_DIR/build-tools/34.0.0" ]; then
    ln -s "$RAW_BT" "$SDK_DIR/build-tools/34.0.0"
  fi
  if [ ! -x "$SDK_DIR/platform-tools/adb" ]; then
    printf '#!/bin/sh\nexit 0\n' > "$SDK_DIR/platform-tools/adb"
    chmod +x "$SDK_DIR/platform-tools/adb"
  fi
fi

# 3. Ensure Godot 4.7 editor_settings has android_sdk_path & java_sdk_path
mkdir -p "$HOME/.config/godot"
ES_FILE="$HOME/.config/godot/editor_settings-4.7.tres"
/usr/bin/python3 - "$ES_FILE" "$SDK_DIR" "$JDK" <<'PY'
import pathlib, re, sys

es_path = pathlib.Path(sys.argv[1])
sdk_dir = sys.argv[2]
jdk_dir = sys.argv[3]

if es_path.exists():
    txt = es_path.read_text(encoding="utf-8")
else:
    txt = '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'

def upsert(text: str, key: str, val: str) -> str:
    pat = re.compile(rf'^{re.escape(key)}\s*=.*$', re.M)
    line = f'{key} = "{val}"'
    if pat.search(text):
        return pat.sub(line, text)
    if not text.endswith("\n"):
        text += "\n"
    return text + line + "\n"

txt = upsert(txt, "export/android/android_sdk_path", sdk_dir)
txt = upsert(txt, "export/android/java_sdk_path", jdk_dir)
es_path.write_text(txt, encoding="utf-8")
PY

echo "== import =="
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

what=${1:-all}
if [ "$what" = "all" ] || [ "$what" = "linux" ]; then
  echo "== Linux x86_64 =="
  "$GODOT" --headless --path . --export-release "Linux" build/linux/Bombliss.x86_64 2>&1 | tail -5
fi
if [ "$what" = "all" ] || [ "$what" = "windows" ]; then
  echo "== Windows x64 =="
  "$GODOT" --headless --path . --export-release "Windows" build/windows/Bombliss.exe 2>&1 | tail -5
fi
if [ "$what" = "all" ] || [ "$what" = "arm64" ]; then
  echo "== Linux arm64 =="
  "$GODOT" --headless --path . --export-release "LinuxARM64" build/linux-arm64/Bombliss.aarch64 2>&1 | tail -5
fi
if [ "$what" = "all" ] || [ "$what" = "android" ]; then
  echo "== Android arm64-v8a (signed release) =="
  "$GODOT" --headless --path . --export-release "Android" build/android/Bombliss.apk 2>&1 | tail -8
fi

echo
echo "== Exported artifacts =="
ls -lh build/linux/Bombliss.x86_64 build/windows/Bombliss.exe build/linux-arm64/Bombliss.aarch64 build/android/Bombliss.apk 2>/dev/null || true
