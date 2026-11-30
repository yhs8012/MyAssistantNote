# 나만의 비서노트 📝

macOS 바탕화면에 **포스트잇처럼 메모를 붙여 두는** 앱입니다.
Apple 캘린더와 **양방향으로 연동**되어, 오늘·내일 일정은 메모로 자동으로 붙고, 메모에 적은 일정은 캘린더에 등록됩니다.

- 메모는 **내 Mac에만** 저장됩니다. 계정·클라우드·인터넷이 필요 없습니다.
- macOS 14 (Sonoma) 이상, Apple 실리콘·인텔 Mac 모두 지원

## 주요 기능

| | |
|---|---|
| 📌 **바탕화면 포스트잇** | 다른 앱 창 뒤, 바탕화면 위에 붙어 있음. 모든 데스크탑(Space)에 표시 |
| 📍 **항상 위에 띄우기** | 급한 메모는 다른 창 위로 |
| 🎨 **7색 파스텔 + 카테고리** | 할 일 · 업무 · 일정 · 아이디어 · 프로젝트 · 개인 · 기타 |
| ✍️ **손글씨 ↔ 깔끔한 글꼴** | 나눔손글씨 펜 포함, 메모마다 전환 |
| 📅 **캘린더 → 메모** | 오늘·내일 일정이 화면 오른쪽에 시간순으로 자동 생성 (반복 일정은 회차별) |
| 🔄 **메모 → 캘린더** | 메모에 날짜를 지정하면 기본 캘린더에 등록, 고치면 캘린더도 갱신 |
| 🗑 **휴지통** | 지운 메모는 7일 동안 보관 |
| 💾 **자동 저장** | 위치·크기·내용이 자동 저장되어 다시 켜도 그대로 |

Google 캘린더도 쓰려면: **시스템 설정 › 인터넷 계정 › Google 추가 › 캘린더 켜기**. Mac의 캘린더 앱에 보이는 모든 캘린더가 연동됩니다.

---

## 설치하기

앱 스토어 앱이 아니라서, 내 Mac에서 직접 만들어(빌드) 설치합니다. 명령어 몇 줄이면 끝나요. (약 5~10분, 대부분 개발 도구 설치 시간)

### 1단계 · 개발 도구 설치 (처음 한 번만)
**터미널**을 엽니다. `⌘ + Space` → "터미널" 입력 → Enter. 아래 명령을 붙여 넣고 Enter:
```bash
xcode-select --install
```
설치 창이 뜨면 **설치**를 누르고 끝날 때까지 기다립니다. ("이미 설치되어 있습니다"라고 나오면 그대로 다음 단계로)

### 2단계 · 내려받고 설치
터미널에 아래 명령을 붙여 넣고 Enter:
```bash
git clone https://github.com/yhs8012/MyAssistantNote.git ~/MyAssistantNote && cd ~/MyAssistantNote && bash install.sh
```
자동으로 **빌드 → `/Applications`에 설치 → 바탕화면에 아이콘 → 실행**까지 진행됩니다.

<details>
<summary>git 명령 대신 ZIP으로 받고 싶다면</summary>

1. 이 페이지 위쪽 초록색 **Code** 버튼 › **Download ZIP**
2. 다운로드 폴더에서 ZIP을 더블클릭해 압축 풀기
3. 터미널에서:
   ```bash
   cd ~/Downloads/MyAssistantNote-main && bash install.sh
   ```
</details>

### 3단계 · 처음 실행할 때
- **"캘린더에 접근하려고 합니다"** 창이 뜨면 **허용**을 누르세요. (거부해도 메모 기능은 그대로 쓸 수 있습니다)
- Dock에 고정: Dock의 앱 아이콘 우클릭 › 옵션 › **Dock에 유지**
- 로그인할 때 자동 실행: 메뉴바 📝 › 설정… › **로그인할 때 자동 실행**

---

## 사용법

| 하고 싶은 것 | 방법 |
|---|---|
| 새 메모 | `⌘N` · Dock 아이콘 클릭 · 메뉴바 📝 › 새 메모 |
| 옮기기 / 크기 조절 | 메모 위쪽 빈 곳을 드래그 / 모서리를 드래그 |
| 카테고리 바꾸기 | 상단 바 맨 왼쪽 이름 클릭 |
| 메모 색 바꾸기 | 🎨 → 7색 중 선택 ("카테고리 색으로 되돌리기"도 가능) |
| 손글씨 ↔ 깔끔한 글꼴 | `Aa` 아이콘 |
| 일정 등록 | 📅 → "날짜 지정" 켜기 → 시간·장소 입력 → 캘린더에 자동 등록 |
| 항상 위에 띄우기 | 📌 (다시 누르면 바탕화면으로) |
| **메모 삭제** | **×** → 확인 (휴지통에 7일 보관) |
| 숨기기 · 카테고리별 보기 · 휴지통 · 설정 | 메뉴바 📝 아이콘 |
| 캘린더 지금 동기화 | `⌘R` |

> ⚠️ 메모의 **×는 "닫기"가 아니라 "삭제"** 입니다. 화면에서 잠시 치우고 싶을 땐 메뉴바 📝 › **전체 숨기기**를 쓰세요.
> 캘린더와 연결된 메모를 지울 때, 확인 창에서 Enter를 누르면 **메모만** 휴지통으로 갑니다. 캘린더 일정까지 지우려면 **"메모와 캘린더 일정 모두 삭제"** 를 직접 눌러야 하고, 이렇게 지운 캘린더 일정은 되살릴 수 없습니다.

---

## 업데이트 · 삭제

**새 버전으로 업데이트** (메모는 그대로 유지됩니다):
```bash
cd ~/MyAssistantNote && git pull && bash install.sh
```

**삭제** (메모 데이터는 물어본 뒤에만 지웁니다. 캘린더 일정은 건드리지 않습니다):
```bash
cd ~/MyAssistantNote && bash uninstall.sh
```

메모 데이터 위치: `~/Library/Application Support/MyAssistantNote/notes.json`

---

## 문제가 생겼을 때

| 증상 | 해결 |
|---|---|
| `xcrun: error` / `swiftc`를 찾을 수 없음 | 1단계 개발 도구 설치를 먼저 해 주세요 |
| "컴파일러와 맞는 macOS SDK가 없습니다" | 개발 도구가 일부만 업데이트된 상태입니다. 터미널에서 `sudo rm -rf /Library/Developer/CommandLineTools` 후 `xcode-select --install`로 다시 설치 |
| 캘린더 일정이 메모로 안 생김 | 메뉴바 📝 › 설정… › 캘린더 연동에서 권한 상태 확인 → **권한 다시 요청** (또는 시스템 설정 › 개인정보 보호 및 보안 › 캘린더에서 켜기) |
| 다시 설치했더니 캘린더 권한을 또 물어봄 | 정상입니다. 내 Mac 전용 임시 서명이라 새로 빌드할 때마다 macOS가 다시 확인합니다 |
| 메모가 화면에 안 보임 | 메뉴바 📝 › **전체 보이기**, 또는 카테고리 보이기 체크 확인 |

---

## 개발자용

- Swift 5.9+ · SwiftUI + AppKit(`NSPanel`) · EventKit · 외부 라이브러리 없음
- `bash build.sh` → `build/나만의 비서노트.app` (swiftc 직접 호출, Xcode 불필요)
- Xcode로 열기: `brew install xcodegen && xcodegen generate` → `MyAssistantNote.xcodeproj`
- 설계 문서·동기화 규칙: [`CLAUDE.md`](CLAUDE.md)

```
MyAssistantNote/
├── App/        앱 시작, Dock 클릭, 메뉴, 삭제 확인
├── Windows/    NotePanel(바탕화면 레벨 창), WindowManager(창 관리·자동 배치)
├── Views/      메모 화면, 색·날짜 선택, 설정, 휴지통, 메뉴바
├── Models/     Note, Category(7색 팔레트), AppSettings
├── Services/   NoteStore(JSON 저장), CalendarService, CalendarSyncEngine(양방향 동기화)
└── Resources/Fonts/  나눔손글씨 펜 + OFL 라이선스
```

## 라이선스

- 코드: [MIT License](LICENSE)
- 손글씨 글꼴 "나눔손글씨 펜"(© 2010 NHN Corporation): [SIL Open Font License 1.1](MyAssistantNote/Resources/Fonts/OFL.txt)
