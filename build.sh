#!/bin/bash
# 나만의 비서노트 빌드 → build/나만의 비서노트.app
# 필요: Xcode 또는 Command Line Tools (xcode-select --install)
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="나만의 비서노트"
BUILD_DIR="build"
APP="$BUILD_DIR/$APP_NAME.app"
ARCH="$(uname -m)"   # arm64(애플 실리콘) 또는 x86_64(인텔)

echo "▶︎ 1/4 이전 빌드 정리"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Fonts"

echo "▶︎ 2/4 Swift 코드 컴파일 ($ARCH)"
# 컴파일러와 버전이 맞는 macOS SDK 찾기
# (개발 도구가 일부만 업데이트되면 기본 SDK가 컴파일러보다 새것이라 빌드가 안 되는 경우가 있음)
SWIFTC="$(xcrun --find swiftc)"
PROBE="$(mktemp -d)"
echo 'import AppKit' > "$PROBE/probe.swift"
SDK=""
CANDIDATES=("$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || true)")
SDK_DIR="$(dirname "$(dirname "$(dirname "$SWIFTC")")")/SDKs"
[ -d "$SDK_DIR" ] || SDK_DIR="/Library/Developer/CommandLineTools/SDKs"
while IFS= read -r s; do CANDIDATES+=("$s"); done < <(ls -d "$SDK_DIR"/MacOSX[0-9]*.sdk 2>/dev/null | sort -rV)
for s in "${CANDIDATES[@]}"; do
  [ -d "$s" ] || continue
  if "$SWIFTC" -typecheck -sdk "$s" -target "$ARCH-apple-macos14.0" "$PROBE/probe.swift" >/dev/null 2>&1; then
    SDK="$s"; break
  fi
done
rm -rf "$PROBE"
if [ -z "$SDK" ]; then
  echo "❌ 컴파일러와 맞는 macOS SDK가 없습니다. 개발 도구를 다시 설치해 주세요:"
  echo "   sudo rm -rf /Library/Developer/CommandLineTools && xcode-select --install"
  exit 1
fi
echo "  SDK: $(basename "$SDK")"

SOURCES=()
while IFS= read -r f; do SOURCES+=("$f"); done < <(find MyAssistantNote -name '*.swift' | sort)
"$SWIFTC" \
  -sdk "$SDK" \
  -parse-as-library -O \
  -target "$ARCH-apple-macos14.0" \
  -o "$APP/Contents/MacOS/MyAssistantNote" \
  "${SOURCES[@]}"

echo "▶︎ 3/4 리소스 복사 (Info.plist, 손글씨 글꼴, 아이콘)"
cp MyAssistantNote/Info.plist "$APP/Contents/Info.plist"
cp MyAssistantNote/Resources/Fonts/* "$APP/Contents/Resources/Fonts/"

ICON_WORK="$BUILD_DIR/icon"
if [ ! -f "$ICON_WORK/AppIcon.icns" ]; then
  mkdir -p "$ICON_WORK/AppIcon.iconset"
  if "$(dirname "$SWIFTC")/swift" -sdk "$SDK" scripts/make_icon.swift "$ICON_WORK/AppIcon-1024.png" >/dev/null 2>&1; then
    for s in 16 32 128 256 512; do
      sips -z $s $s "$ICON_WORK/AppIcon-1024.png" --out "$ICON_WORK/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
      d=$((s * 2))
      sips -z $d $d "$ICON_WORK/AppIcon-1024.png" --out "$ICON_WORK/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
    done
    iconutil -c icns "$ICON_WORK/AppIcon.iconset" -o "$ICON_WORK/AppIcon.icns"
  else
    echo "  (아이콘 생성은 건너뜀 — 앱은 정상 동작)"
  fi
fi
[ -f "$ICON_WORK/AppIcon.icns" ] && cp "$ICON_WORK/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

echo "▶︎ 4/4 서명 (내 Mac 전용 임시 서명)"
# 인터넷에서 받은 ZIP으로 빌드하면 '다운로드됨' 표시(격리 속성)가 파일에 따라붙으므로 지운다
xattr -cr "$APP" 2>/dev/null || true
codesign --force --deep --sign - "$APP"

echo ""
echo "✅ 빌드 완료: $APP"
echo "   바로 실행:  open \"$APP\""
echo "   설치하기:   ./install.sh"
