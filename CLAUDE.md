# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> **구조 안내**: 이 파일은 **프로젝트 요약 + 핵심 규칙 + 레퍼런스 인덱스**만 담는 허브입니다.
> 주제별 상세 내용은 `docs/claude/` 에 있으며, **필요할 때 해당 파일을 `Read` 로 열어** 참고합니다.
> 다른 에이전트(Codex 등)는 `AGENTS.md`를 진입점으로 삼아 이 파일을 그대로 저장소 지침으로 읽는다.

## Project Overview

**온도필름** (`TempFilm`) — SwiftUI · iOS 26.0+ · iPhone 전용 · 세로 고정 · Swift 6 언어 모드

- **목적**: 촬영 순간의 동네 이름·기온·날씨·날짜가 필름 프레임 하단에 아날로그 감성으로 자동 각인되는 원탭 빈티지 필름 카메라
- **UI 언어**: 한국어
- **번들 ID**: `com.app.tempfilm` (테스트 `com.app.tempfilm.tests`)
- **현재 상태**: 카메라 · 현상소 · 필름 랩 3탭 구현. 필름 12종(날씨 계열 3 × 4), 첫 실행 시작 카드와 안내 말풍선 2단계.
  시뮬레이터는 Mock 카메라·날씨로 전체 흐름이 돈다.

## 아키텍처 한눈에

**SwiftUI + `@Observable` MV 패턴** — ViewModel 을 두지 않는다.

```
View → @Observable 모델·서비스 (CameraEngine · LocationWeatherService · FilmRenderer)
```

- 앱 타겟 1개 + 단위 테스트 타겟 1개. 모듈 분리·서버·DTO 계층·외부 의존성 없음.
- 상세: `docs/claude/architecture.md`

### 폴더 구조

```
TempFilm/
├── Project.swift · Tuist.swift · Makefile · mise.toml · TempFilm.entitlements
├── Sources/
│   ├── App/        TempFilmApp(진입점·서비스 주입) · RootView(탭·액세서리·프리뷰) · DebugLaunch(DEBUG 실행 인자)
│   ├── Models/     Shot(SwiftData) · CutInfo(각인) · FilmOptions(프리셋·계열·프레임·비율) · Weather(날씨·무드)
│   ├── Services/   CameraEngine · LiveCameraFeed · MockCameraFeed · FilmRenderer · FilmPreviewView(Metal)
│   │               LocationWeatherService · OpenMeteo · MockWeatherSource · PhotoLibrary · ExportedCut
│   └── Views/
│       ├── Camera/   CameraScreen · StampLine · ShutterButton · ResultPreview · WelcomeCard · FocusSquare
│       ├── Darkroom/ DarkroomScreen · CutDetailScreen
│       ├── Lab/      FilmLabScreen
│       ├── Sheets/   FilmSwapSheet · SettingsSheet
│       └── Common/   DesignTokens · MeshBackground · GlassSegmentedPicker · CutView · BottomAccessory
│                     CoachBubble · FamilyHeader
├── Resources/      Assets · PrivacyInfo.xcprivacy · SampleScene.jpg(필름 견본) · MockScenes/(DEBUG 전용)
└── Tests/          AppConfiguration · Stamp · WeatherCode · FilmRenderer · FilmCatalog · CameraZoom
```

## 핵심 규칙 (항상 적용)

1. **상태 관리는 `@Observable` 만** — `ObservableObject`/`@StateObject`/`@ObservedObject`/`@Published` 금지.
2. **ViewModel 금지** — View 는 화면 상태를 `@State` 로 들고, 장치·시스템 작업은 서비스에 맡긴다.
3. **View 는 AVFoundation·CoreLocation·WeatherKit·Core Image 를 직접 다루지 않는다** — 각각
   `CameraEngine`·`LocationWeatherService`·`FilmRenderer` 를 거친다.
4. **카메라·날씨는 Mock 제공자를 둔다** — 시뮬레이터에서 전체 화면 흐름이 동작해야 한다. Mock 데이터는 `#if DEBUG` 가드.
5. **외부 의존성 추가 금지** — 필요하면 먼저 사용자에게 묻는다.
6. **글자가 잘리면 안 된다** — `…` 말줄임·화면 밖 잘림·다른 UI 에 가려짐 금지. 가장 작은 기기(SE)에서 확인한다.
7. **식별자에 의미 없는 숫자 접미사 금지.**
8. **커밋·PR·이슈에 AI 작성 흔적(attribution) 절대 금지.**
9. **작업 브랜치명은 `{타입}/{이슈번호}`** (원격 저장소 연결 후) — 상세: `docs/claude/git-workflow.md`
10. **deprecated 경고는 0개로 유지한다** — Debug 빌드는 `-Werror DeprecatedDeclaration` 으로 deprecated 사용을 에러로 막는다.
    새로 걸리면 경고 억제로 숨기지 말고 SDK 헤더로 대체 API 를 확인해 그 자리에서 바꾼다. 상세: `docs/claude/build-and-modules.md`

## 코딩 스타일 (요약)

- 들여쓰기 4 spaces · 줄 길이 최대 99자 · 외부 불필요 상태는 `private`
- View 내부 전용 상수는 `fileprivate enum Constants`
- MARK: `// MARK: - Property` / `// MARK: - Body` / `// MARK: - Function`
- 작성자 표기는 `euijjang97` — 소스 헤더 `//  Created by euijjang97 on {날짜}.`, 문서는 `제옹(euijjang97)`
- 상세: `docs/claude/coding-style.md`

## 빌드 명령 (요약)

```bash
cd TempFilm && mise trust && make bootstrap  # 최초 1회: mise.toml 신뢰 + tuist 설치
# tuist 를 이미 설치했다면 mise 대신 직접 지정해도 된다: make build TUIST=<tuist 경로>
cd TempFilm && make build      # generate + 시뮬레이터 빌드
cd TempFilm && make test       # generate + 단위 테스트
cd TempFilm && make open       # generate + Xcode 열기
```

- Tuist 버전은 `TempFilm/mise.toml`(`4.208.0`)로 고정. 생성물(`*.xcodeproj`·`*.xcworkspace`·`Derived/`)은 커밋하지 않는다.
- 상세(서명·WeatherKit entitlement): `docs/claude/build-and-modules.md`
- DEBUG 실행 인자(시뮬레이터 캡처용): `-tab camera|darkroom|lab` · `-seedSampleShots` · `-denyWeather` ·
  `-showResult` · `-showDetail` · `-showSwapSheet` · `-showSettings` ·
  `-scrollToBottom`(스크롤 화면을 맨 아래에서 시작) · `-weatherMood clear|rain|cloudy|snow|night`(Mock 날씨 바꾸기) ·
  `-zoom 2`(Mock 카메라 2× 시작) · `-showFocus`(초점 사각형을 뷰파인더 중앙에 표시) ·
  `-stampsNeighborhood NO`(동네 각인 끄기, `@AppStorage` 덮어쓰기)
- 첫 실행 상태는 `@AppStorage` 값을 실행 인자로 덮어쓴다: `-hasStarted YES -coachStep done`(시작 카드·말풍선 없이,
  새로 깐 시뮬레이터 캡처에는 붙인다) · `-hasStarted NO`(시작 카드) · `-coachStep stamp|film`(말풍선 ①·②).
  인자로 준 값은 앱이 바꿔도 다시 인자 값으로 읽히므로 캡처용으로만 쓴다.

## 상세 레퍼런스 (필요 시 Read)

| 주제 | 문서 | 언제 읽나 |
|------|------|----------|
| 빌드 · 서명 · WeatherKit | `docs/claude/build-and-modules.md` | 빌드 설정, 실기기 실행, 파일 추가 |
| 아키텍처 | `docs/claude/architecture.md` | View·모델·서비스 작업 |
| 디자인 시스템 | `docs/claude/design-system.md` | UI 작업 |
| 코딩 스타일 & 네이밍 | `docs/claude/coding-style.md` | 네이밍 판단이 필요할 때 |
| Git Workflow | `docs/claude/git-workflow.md` | 브랜치/커밋/PR/이슈 |
| PR 리뷰 | `docs/claude/pr-review.md` | PR 리뷰 작성 시 |
| Apple 프레임워크 가이드 | `docs/claude/apple-frameworks/INDEX.md` | 신규 Apple API(Liquid Glass · 동시성 등)를 다룰 때 |
