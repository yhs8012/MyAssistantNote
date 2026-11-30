#!/bin/bash
# 빌드 → /Applications 설치 → 바탕화면에 별칭 아이콘 → 실행
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="나만의 비서노트"

# 개발 도구(Command Line Tools)가 없으면 설치 창을 띄우고 멈춘다
if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "⚠️  개발 도구(Command Line Tools)가 필요합니다. 설치 창을 띄울게요."
  echo "   설치가 끝나면 이 명령을 다시 실행해 주세요:  bash install.sh"
  xcode-select --install 2>/dev/null || true
  exit 1
fi

bash ./build.sh

echo ""
echo "▶︎ 실행 중인 앱 종료"
osascript -e "tell application id \"com.hslee.MyAssistantNote\" to quit" >/dev/null 2>&1 || true
sleep 1

echo "▶︎ /Applications 에 설치"
rm -rf "/Applications/$APP_NAME.app"
cp -R "build/$APP_NAME.app" "/Applications/"

echo "▶︎ 바탕화면에 별칭 아이콘 만들기"
if [ ! -e "$HOME/Desktop/$APP_NAME" ] && [ ! -e "$HOME/Desktop/$APP_NAME.app" ]; then
  osascript -e "tell application \"Finder\" to make alias file to POSIX file \"/Applications/$APP_NAME.app\" at desktop" >/dev/null \
    || echo "  (별칭을 못 만들었어요. Finder에서 직접 만들어 주세요)"
fi

echo "▶︎ 실행"
open "/Applications/$APP_NAME.app"

echo ""
echo "✅ 설치 완료!"
echo "   Dock에 고정: Dock의 앱 아이콘을 우클릭 › 옵션 › 'Dock에 유지'"
echo "   로그인 시 자동 실행: 메뉴바 아이콘 › 설정… › '로그인할 때 자동 실행'"
