# CLAUDE.md — 나만의 비서노트

## 프로젝트 개요
**나만의 비서노트**는 macOS 바탕화면에 포스트잇처럼 메모를 여러 장 붙여 두고, 할 일과 일정을 적는 개인용 네이티브 앱이다.
Dock 아이콘이나 바탕화면 아이콘으로 바로 열 수 있다. Apple 캘린더와는 **양방향으로 연동**한다. 메모에 적은 일정은 캘린더에 등록되고, 캘린더 일정은 메모로 자동 생성된다.

- **앱 표시 이름**: 나만의 비서노트 (`CFBundleDisplayName`)
- **코드·프로젝트 이름**: `MyAssistantNote` (Xcode 타깃·폴더·번들 ID는 영문 사용)
- **번들 ID**: `com.hslee.MyAssistantNote`

- **사용자**: 나 혼자 (비개발자 — 코드 설명은 쉽게, 작업 후 무엇이 바뀌었는지 한국어로 요약)
- **플랫폼**: macOS 전용 (macOS 14 Sonoma 이상)
- **저장**: 내 Mac에만 저장 (클라우드·계정 없음, 오프라인 동작)

## 기술 스택
- **언어/UI**: Swift 5.9+, SwiftUI (메모 내용) + AppKit `NSPanel` (바탕화면에 떠 있는 창 제어)
- **캘린더**: EventKit (Apple 캘린더 — 시스템 설정에서 Google 계정을 추가하면 Google 캘린더도 함께 연동됨)
- **저장**: `Codable` JSON 파일 → `~/Library/Application Support/MyAssistantNote/notes.json`
- **빌드**: `build.sh`(swiftc 직접 호출, Command Line Tools만 있으면 됨) / `install.sh`(빌드 + /Applications 설치). Xcode가 필요하면 `project.yml`로 XcodeGen 생성. 외부 라이브러리 없음
  - `build.sh`는 컴파일러와 버전이 맞는 macOS SDK를 자동으로 고른다 (개발 도구가 일부만 업데이트되면 기본 SDK가 컴파일러보다 새것이라 빌드가 안 됨)

## 핵심 기능 (MVP)

### 1. 포스트잇 여러 장
- 메모 1장 = 독립된 창 1개. 드래그로 위치 이동, 모서리로 크기 조절
- 위치·크기·내용은 자동 저장 → 앱을 다시 켜면 그 자리에 그대로 복원
- 새 메모: `⌘N`, Dock 아이콘 클릭, 또는 메뉴바 아이콘
- 삭제: 메모 우측 상단 × → 확인 후 삭제 (최근 삭제 7일 보관)
  - 캘린더와 연결된 메모는 확인 창의 기본 버튼(Enter)을 **"메모만 삭제"**로 둔다. 되살릴 수 없는 "메모와 캘린더 일정 모두 삭제"는 직접 눌러야 한다
- 모든 데스크탑(Space)에 동일하게 표시, Mission Control에서 사라지지 않게 처리

### 2. 바탕화면에 붙이기 (창 레벨)
- 기본: **바탕화면 레벨** — 다른 앱 창 뒤, 바탕화면 아이콘 위에 고정
- 메모별 토글: **항상 위에 띄우기** (급한 할 일용)
- 메모를 클릭하면 바로 편집, 바깥 클릭 시 자동 저장

### 3. 색상·카테고리
**색상 팔레트 (7종, 파스텔 포스트잇 톤)**

| # | 이름 | HEX | 기본 카테고리 |
|---|------|-----|--------------|
| 1 | 레몬 | `#FFF3A3` | 할 일 |
| 2 | 피치 | `#FFD6B0` | 업무 |
| 3 | 로즈 | `#FFC6D3` | 일정 (캘린더 자동 메모) |
| 4 | 라벤더 | `#E2D4FF` | 아이디어 |
| 5 | 스카이 | `#C9E6FF` | 프로젝트 |
| 6 | 민트 | `#C8F2DC` | 개인 |
| 7 | 그레이 | `#E6E6E6` | 기타 |

- 카테고리를 고르면 그 카테고리의 기본 색이 자동으로 적용된다
- **메모별로 색을 직접 고를 수 있다**: 메모 상단 바의 🎨 버튼(SF Symbol `paintpalette`)을 누르면 7색 동그라미가 나오고, 고른 색이 그 메모에만 적용된다 (카테고리는 그대로 유지)
- 메모별로 고른 색은 카테고리를 바꿔도 유지한다. "카테고리 색으로 되돌리기" 옵션을 둔다
- 카테고리 이름·기본 색은 설정에서 바꿀 수 있지만, 팔레트는 7색으로 고정한다
- 글자색은 모든 배경에서 잘 읽히도록 짙은 회색(`#333333`)을 쓴다. 다크 모드에서도 메모 배경은 파스텔을 유지한다
- 메뉴바에서 카테고리별 보이기/숨기기

### 3-1. 메모 글꼴 (손글씨 ↔ 시스템)
- 메모 상단 바에 **글꼴 전환 아이콘 1개**를 둔다. SF Symbol은 `textformat`을 쓰고, 누를 때마다 두 글꼴이 번갈아 바뀐다
  - ✍️ **손글씨**: 나눔손글씨 펜(Nanum Pen Script, OFL 라이선스)을 앱에 포함한다. 시스템 글꼴보다 크게(+4pt) 표시한다
  - 🔤 **시스템**: SF Pro / Apple SD 산돌고딕 Neo (macOS 기본)
- 아이콘 툴팁: "손글씨로 보기" / "깔끔한 글꼴로 보기"
- 글꼴은 메모마다 저장한다. 새 메모의 기본 글꼴은 설정에서 고른다 (초기값: 손글씨)
- 손글씨 글꼴을 불러오지 못하면 시스템 글꼴로 대신 표시한다
- 폰트 파일 위치: `Resources/Fonts/NanumPenScript-Regular.ttf`, `Info.plist`의 `ATSApplicationFontsPath`에 등록하고 라이선스 파일도 함께 넣는다

**메모 상단 바 구성 (왼쪽 → 오른쪽)**
`카테고리 선택` · `🎨 색상` · `Aa 글꼴 전환` · `📅 날짜` · `📌 항상 위` · `× 삭제`

### 4. 캘린더 연동 (양방향)
업무 캘린더와 개인 캘린더를 나누지 않는다. **Mac에 등록된 모든 캘린더**를 한꺼번에 다룬다.

**메모 → 캘린더**
- 메모에 날짜·시간을 지정하면 **기본 캘린더**(`defaultCalendarForNewEvents`)에 이벤트를 만든다
- 매핑: 메모 제목 → 이벤트 제목, 메모 본문 → 이벤트 메모(notes), 날짜·시간 → 시작/종료 (종료 시간이 없으면 1시간, 날짜만 있으면 종일 일정)
- 메모를 수정하면 연결된 이벤트도 갱신하고, 메모를 삭제하면 이벤트도 삭제한다 (삭제 전에 확인 창을 띄운다)

**캘린더 → 메모 (자동 생성)**
- 대상: 모든 캘린더에서 **오늘 + 내일** 일정
- 일정 1개마다 포스트잇 1장을 자동으로 만들고, 카테고리는 **일정 🟥**으로 둔다
- 메모 상단에 시간·장소, 본문에 이벤트 메모를 표시한다
- 자동 생성 메모는 화면 오른쪽에 시간순 세로 정렬로 배치한다. 사용자가 옮긴 위치는 기억한다
- 같은 일정으로 메모를 중복 생성하지 않는다: `calendarEventID` + 시작 시간으로 확인한다. 반복 일정은 회차별로 구분한다
  - 회차 구분에는 **원래 회차 시각**을 쓴다. 따로 수정된 회차는 EventKit이 옮긴 시각을 주므로 `eventIdentifier` 끝의 `/RID=<2001-01-01부터의 초>`에서 읽는다
  - 따로 수정된 회차는 `hasRecurrenceRules == false`, `isDetached == true`로 나온다 → 반복 일정 판단에 둘 다 본다
  - 캘린더 앱이 반복 일정을 쪼개면 `eventIdentifier`가 통째로 바뀐다 → ① ID ② `/RID=` 앞부분 + 원래 회차 ③ 연결이 끊긴 메모 중 원래 회차·시작 시간이 같은 것 순서로 짝을 찾는다

**동기화 규칙**
- 동기화 시점: 앱 시작할 때, `EKEventStoreChanged` 알림이 올 때(캘린더 앱에서 바꾸면 즉시 반영), 그리고 15분마다 한 번
- 캘린더에서 일정이 바뀌면 → 연결된 메모를 갱신하고, 일정이 삭제되면 → 메모를 휴지통으로 옮긴다
- 메모에서 수정하면 → 캘린더에 반영한다
- 충돌이 나면 **마지막으로 수정한 쪽이 이긴다** (`updatedAt`과 이벤트 `lastModifiedDate`를 비교)
- 지난 일정 메모는 다음 날 자정에 자동으로 휴지통으로 옮긴다 (설정에서 끌 수 있음)
- 설정에서 자동 생성 기간(오늘만 / 오늘+내일 / 7일)과 자동 생성 켜기·끄기를 고를 수 있다

**권한**
- macOS 14 이상은 `requestFullAccessToEvents()` 사용 (양방향이라 전체 접근 권한이 필요)
- `Info.plist`: `NSCalendarsFullAccessUsageDescription` = "나만의 비서노트가 캘린더 일정을 메모로 보여주고, 메모의 일정을 캘린더에 등록하기 위해 접근합니다."
- 권한을 거부하면 캘린더 기능만 끄고 앱은 정상 동작하며, 설정 화면에 "권한 다시 요청" 버튼을 둔다

### 5. 실행 방법
- `/Applications`에 설치 → Dock 고정 + 바탕화면에 별칭(alias) 아이콘
- 로그인 시 자동 실행 옵션 (`SMAppService`)
- 메뉴바 아이콘: 새 메모 / 전체 보이기·숨기기 / 카테고리 필터 / 설정 / 종료

## 범위 밖 (지금은 안 만듦)
- 체크리스트·완료 처리, 마감 알림(푸시) → 2차 버전 후보
- iPhone·다른 PC 동기화, 클라우드 백업
- Windows 지원

## 데이터 모델
```swift
struct Note: Codable, Identifiable {
    let id: UUID
    var title: String
    var body: String
    var categoryID: UUID
    var customColor: NoteColor?   // nil이면 카테고리 기본 색 사용
    var fontStyle: NoteFontStyle  // .handwriting / .system
    var frame: CGRect          // 창 위치·크기
    var alwaysOnTop: Bool
    var startDate: Date?          // 일정 시작
    var endDate: Date?            // 일정 종료
    var isAllDay: Bool
    var location: String?
    var calendarEventID: String?  // EventKit eventIdentifier
    var calendarExternalID: String? // calendarItemExternalIdentifier (단일 일정의 ID가 바뀔 때 보조용)
    var eventOccurrenceDate: Date? // 반복 일정 '원래' 회차 시각
    var source: NoteSource        // .manual(직접 작성) / .calendar(자동 생성)
    var userMovedFrame: Bool      // 자동 배치 대신 사용자가 옮긴 위치 유지
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?       // 휴지통 (7일 후 영구 삭제)
}

enum NoteSource: String, Codable { case manual, calendar }

enum NoteColor: String, Codable, CaseIterable {   // 7색 고정 팔레트
    case lemon, peach, rose, lavender, sky, mint, gray
}

enum NoteFontStyle: String, Codable { case handwriting, system }

struct Category: Codable, Identifiable {
    let id: UUID
    var name: String
    var defaultColor: NoteColor
    var isVisible: Bool
}
```

## 폴더 구조
```
MyAssistantNote/
├── App/            # MyAssistantNoteApp.swift, AppDelegate (Dock 클릭·로그인 실행)
├── Windows/        # NotePanel.swift (NSPanel 서브클래스, 창 레벨·Space 설정)
├── Views/          # NoteView, CategoryPicker, SettingsView, MenuBarView
├── Models/         # Note, Category
├── Services/       # NoteStore (JSON 저장/불러오기)
│                   # CalendarService (EventKit 읽기·쓰기, 권한)
│                   # CalendarSyncEngine (양방향 동기화·중복 방지·충돌 처리)
└── Resources/      # Assets (앱 아이콘, 7색 팔레트 Color Set)
    └── Fonts/      # NanumPenScript-Regular.ttf + OFL 라이선스
```

## 개발 규칙
- 한 번에 기능 하나씩 → 빌드·실행 확인 후 다음 단계
- 저장은 디바운스(0.5초)로 자동 저장, 앱 종료 시 강제 저장
- JSON 저장 실패 시 기존 파일을 덮어쓰지 않도록 임시 파일에 쓰고 교체 (데이터 유실 방지)
- 권한(캘린더) 관련 문구는 한국어로 `Info.plist`에 작성
- 커밋 메시지는 한국어, 기능 단위로

## 개발 순서 (마일스톤)
1. 빈 메모 창 1장 띄우기 + 바탕화면 레벨 고정
2. 여러 장 생성·이동·크기 조절 + JSON 저장/복원
3. 7색 팔레트·카테고리·메모별 색 선택 + 글꼴 전환 아이콘 + 메뉴바 아이콘
4. Dock 클릭·로그인 자동 실행·바탕화면 아이콘
5. 캘린더 연동
   - 5-1. 권한 요청 + 캘린더 일정 읽어오기
   - 5-2. 캘린더 → 메모 자동 생성 (중복 방지 포함)
   - 5-3. 메모 → 캘린더 등록·수정·삭제
   - 5-4. 변경 감지·충돌 처리·지난 일정 정리
6. 다듬기: 단축키, 휴지통, 앱 아이콘

## 테스트 체크리스트 (캘린더)
- [x] 캘린더 앱에서 일정 추가 → 몇 초 안에 메모 생성
- [x] 같은 일정이 메모로 두 번 생기지 않음 (앱 재시작 후에도)
- [x] 메모에서 시간 변경 → 캘린더 앱에 반영
- [x] 캘린더에서 일정 삭제 → 메모가 휴지통으로 이동
- [x] 반복 일정(매주 회의)이 회차별 메모로 정상 생성
- [x] 반복 일정의 회차를 따로 수정·이동하거나, 캘린더 앱이 반복 일정을 쪼개도 메모가 중복되지 않음
- [ ] 권한 거부 상태에서도 앱이 멈추지 않음 (미확인)

## 결정 완료
- [x] 앱 이름: 나만의 비서노트
- [x] 캘린더 연동: 양방향 (메모 ↔ 캘린더)
- [x] 업무/개인 캘린더 구분 없음 — 모든 캘린더 사용, 새 일정은 기본 캘린더에 생성
- [x] 색상: 7색 고정 팔레트, 카테고리 기본 색 + 메모별 색 직접 선택
- [x] 글꼴: 메모 상단 바 아이콘으로 손글씨 ↔ 시스템 전환 (메모별 저장)
