#!/bin/bash
# 나만의 비서노트 삭제: 앱 + 바탕화면 별칭을 지운다. 메모 데이터는 물어본 뒤에만 지운다.
set -u
APP_NAME="나만의 비서노트"
DATA_DIR="$HOME/Library/Application Support/MyAssistantNote"

echo "▶︎ 실행 중인 앱 종료"
osascript -e 'tell application id "com.hslee.MyAssistantNote" to quit' >/dev/null 2>&1 || true
sleep 1

echo "▶︎ /Applications 에서 앱 삭제"
rm -rf "/Applications/$APP_NAME.app"

echo "▶︎ 바탕화면 별칭 삭제"
rm -f "$HOME/Desktop/$APP_NAME"

if [ -d "$DATA_DIR" ]; then
  echo ""
  read -r -p "메모 데이터($DATA_DIR)도 지울까요? 지우면 되살릴 수 없습니다. [y/N] " answer
  if [ "$answer" = "y" ] || [ "$answer" = "Y" ]; then
    rm -rf "$DATA_DIR"
    echo "  메모 데이터를 지웠습니다."
  else
    echo "  메모 데이터는 남겨 두었습니다. 다시 설치하면 그대로 이어서 쓸 수 있어요."
  fi
fi

echo ""
echo "✅ 삭제 완료"
echo "   캘린더 일정은 지우지 않았습니다."
echo "   '로그인할 때 자동 실행'을 켜 두었다면: 시스템 설정 › 일반 › 로그인 항목에서 정리됩니다."
