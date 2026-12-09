# Architecture

> 핵심 요약은 `CLAUDE.md` 참고.

- 작성자: 제옹(euijjang97)

## SwiftUI + `@Observable` MV 패턴

```
View ── 읽기/호출 ──▶ @Observable 모델·서비스
```

- ViewModel · UseCase · Repository · DIContainer 를 두지 않는다.
- 화면에만 필요한 상태는 View 의 `@State private var`.
- 여러 화면이 공유하는 객체는 App 에서 만들어 `.environment(_:)` 로 내려준다.

## 서비스

| 타입 | 책임 |
|------|------|
| `CameraEngine` | 카메라 권한·세션·촬영 (AVFoundation) |
| `LocationWeatherService` | 위치 권한, 현재 위치의 기온·날씨 (CoreLocation · WeatherKit) |
| `FilmRenderer` | 촬영 이미지에 필름 효과 적용 |

- 카메라와 날씨는 프로토콜로 받고, 시뮬레이터에서는 Mock 제공자를 주입한다.
  시뮬레이터에는 카메라가 없고, WeatherKit 은 등록된 App ID 서명이 없으면 실패한다.
- Mock 데이터는 `#if DEBUG` 가드.

## 동시성

Swift 6 언어 모드, 기본 actor 격리는 `nonisolated`(설정하지 않음). UI 상태를 가진 타입에는 `@MainActor` 를 명시한다.

## 파일 배치

`TempFilm/Sources/` 아래 `App/`(진입점) · `Views/` · `Models/` · `Services/`.

## 카메라 화면 구성

카메라에서는 찍는 일만 남긴다. 탭 바를 빼고 늘 보이는 터치 요소는 **최근 컷 · 셔터 · 촬영 옵션 · 필름 바** 넷이다.
배경 설계: `docs/superpowers/specs/2026-12-09-camera-simplify-film-expansion-design.md` 3장.

| 요소 | 위치 · 동작 | 근거 |
|------|------------|------|
| 뷰파인더 | 위쪽 정렬. 그 위에 컨트롤이 없다(말풍선만 일시적으로 뜬다). 카메라 탭은 내비게이션 바를 숨긴다 | `CameraScreen.swift:58-75` |
| 각인 줄 `StampLine` | 뷰파인더 바로 아래. 카메라 화면의 유일한 날씨 표시 | `StampLine.swift:24-36` |
| 최근 컷 | 촬영 행 왼쪽. 누르면 현상소 탭 | `CameraScreen.swift:256-280` |
| 셔터 | 촬영 행 가운데. 카메라가 `running` 이 아니거나 현상 중이면 비활성 | `CameraScreen.swift:184-187` |
| 촬영 옵션 | 촬영 행 오른쪽, 시스템 `Menu`. 프레임 → 비율 → 플래시 → 설정 순서(`.menuOrder(.fixed)`) | `CameraScreen.swift:198-241` |
| 필름 바 `BottomAccessory` | `tabViewBottomAccessory`. 세 탭 모두에 보이고 누르면 필름 시트가 열린다 | `RootView.swift:63-66` |

- 각인 줄은 날씨 상태에 따라 역할이 바뀐다. `ready`·`loading` 은 표시 전용(`loading` 은 "날씨 읽는 중"을 덧붙임),
  `denied`·`failed` 일 때만 무드 태그를 고르는 `Menu` 가 된다. 메뉴 마지막 항목은 `denied` 면 "위치 권한 설정 열기",
  `failed` 면 "날씨 다시 읽기"(`weather.refresh(force: true)`)다(`StampLine.swift:80-126`).
- 플래시가 켜져 있으면 촬영 옵션 버튼 우상단에 번개 배지가 붙고 VoiceOver 값이 "플래시 켜짐"이 된다(`CameraScreen.swift:230-240`).
- 설정 시트로 가는 길은 촬영 옵션 메뉴의 "설정" 하나다(`CameraScreen.swift:220`).

## 필름 카탈로그와 추천

필름은 `FilmPreset` 12종이고, `FilmFamily` 3계열에 4종씩 속한다(`FilmOptions.swift:22-64`).

| `FilmFamily` | `label` | 필름(`FilmPreset` case) |
|------|------|------|
| `daylight` | 맑은 날 | `warmDaylight` · `goldenHour` · `summerFade` · `monoTriX` |
| `overcast` | 흐리고 젖은 날 | `rainyCool` · `cloudyMatte` · `snowBlue` · `monoSoft` |
| `night` | 밤 | `nightCine` · `neonTeal` · `sodiumLamp` · `monoNight` |

- `FilmFamily.presets` 는 `FilmPreset.allCases` 에서 계열이 같은 것을 거른다. 계열을 더하면 시트와 필름 랩에 섹션이 하나 는다.
- **rawValue 는 바꾸거나 지우지 않는다.** `Shot.preset` 이 rawValue 로 저장되고, 저장소에 enum 에 없는 값이 있으면
  SwiftData fetch 가 오류가 아니라 프로세스 종료로 끝난다(설계 문서 5.5 의 실험). 없애고 싶은 필름은 목록에서만 숨긴다.
  `FilmCatalogTests` 가 rawValue 목록을 고정한다.
- 필터 값은 `FilmRenderer.apply(_:to:)` 에 있다. 저장된 JPEG 에는 필터가 구워져 있어 레시피를 고쳐도 옛 컷은 변하지 않는다.

무드 → 계열 → 추천은 `WeatherMood` 가 정한다(`Weather.swift:172-196`).

| `WeatherMood` | `family` | `suggestedPreset` |
|------|------|------|
| `clear` | `daylight` | `warmDaylight` |
| `sunset` | `daylight` | `goldenHour` |
| `rain` | `overcast` | `rainyCool` |
| `cloudy` | `overcast` | `cloudyMatte` |
| `snow` | `overcast` | `snowBlue` |
| `night` | `night` | `nightCine` |

- 기준 무드: 날씨를 읽었으면 `snapshot.mood`, `denied`·`failed` 면 고른 무드 태그의 `moodTag.mood`, `loading` 이면 추천하지 않는다
  (`BottomAccessory.swift:32-41`, `FilmSwapSheet.swift:20-23`).
- `sunset` 은 실제 날씨로는 나오지 않는다. `WeatherSnapshot.mood` 는 `isDay ? condition.mood : .night` 이고
  `SkyCondition.mood` 에 sunset 이 없다(`Weather.swift:41-48, 78`). 무드 태그 "노을"을 골랐을 때만 생긴다.
- `recommendation(excluding:)` 은 장착한 필름이 추천과 같으면 `nil` 이다. 필름 바는 이 값이 있을 때만 둘째 줄에 추천을 쓴다.

### 필름을 바꾸는 곳

| 곳 | 역할 |
|------|------|
| 필름 시트 `FilmSwapSheet` | **고르는 곳.** 카메라에서 필름을 바꾸는 진입점은 필름 바 → 시트 하나다. 맨 위 "오늘의 필름" 카드(날씨 요약 + 추천 행), 그 아래 계열 섹션 3개(2열 타일). 오늘 계열이 맨 위로 오고, 타일을 누르면 바로 장착되며 시트는 닫히지 않는다. 열 때 장착 필름이 맨 위 계열 밖이면 그 타일로 스크롤한다(`FilmSwapSheet.swift:26-50, 186-190`) |
| 필름 랩 `FilmLabScreen` | **알아보는 곳.** 계열 순서는 고정(맑은 날 → 흐리고 젖은 날 → 밤)이고 오늘 계열에 "오늘" 태그만 붙는다. 행마다 장착 버튼이 있다(`FilmLabScreen.swift:23-41, 69-75`) |

프레임·비율·플래시는 촬영 옵션 메뉴 한 곳에서만 바꾼다. 찍은 컷의 프레임은 컷 상세에서 바꾼다.

## 첫 실행 흐름

```
앱 실행 → WelcomeCard(카메라·날씨 시작 전) → [시작하기]
        → camera.start()(카메라 권한) → weather.refresh()(위치 권한) → hasStarted = true
        → 카메라 화면 + 말풍선 ① stamp → 셔터 또는 말풍선 탭 → ② film → 시트 열기 또는 말풍선 탭 → done
```

저장 키는 `StorageKey.hasStarted`(`Bool`, 기본 `false`)와 `StorageKey.coachStep`(`CoachStep`: `stamp`·`film`·`done`, 기본 `stamp`)이다.

- **권한 순서는 카메라 → 위치.** `RootView.start()` 가 `await camera.start()` → `await weather.refresh()` → `hasStarted = true` 를
  차례로 부른다. 알림 응답이 끝날 때까지 카드가 남는다(`RootView.swift:94-99`).
- **`hasStarted == false` 인 동안 카메라와 날씨를 시작하지 않는다.** `RootView.prepare()` 와 `scenePhase` 의 새로고침,
  `CameraScreen` 의 `.task(id: hasStarted)` 가 모두 이 값으로 막는다(`RootView.swift:86-89, 101-111`, `CameraScreen.swift:77-80`).
  이 가드가 없으면 카드보다 권한 알림이 먼저 뜬다.
- 시작 카드는 `RootView` 의 오버레이라 탭 바·필름 바까지 덮는다(`RootView.swift:75-80`). 버튼의 중복 탭은 `WelcomeCard` 의
  `@State isStarting` 으로 막는다(`WelcomeCard.swift:66-73`).
- 말풍선은 한 번에 하나, 뷰파인더 안 아래쪽에 뜬다. 조건은 `CameraScreen.coachMessage` 에 있다(`CameraScreen.swift:146-157`).

| 단계 | 보이는 조건 | 넘어가는 조건 |
|------|------------|--------------|
| `stamp` | 시작을 마쳤고, 결과 화면이 없고, 카메라가 `running` | 말풍선 탭 또는 셔터 → `film` (`CameraScreen.swift:296, 308-310`) |
| `film` | 결과 화면이 없고, 저장된 컷이 1개 이상, 현상 중이 아님 | 말풍선 탭 → `done`, 필름 시트를 열면 → `done` (`RootView.swift:83-85`) |

- 설정의 "안내 다시 보기"는 `coachStep` 만 `stamp` 로 되돌리고 시트를 닫는다. 권한은 다시 묻지 않는다(`SettingsSheet.swift:85-95`).
- 카메라 권한을 거절하면 뷰파인더 자리에 "카메라를 쓸 수 없어요" 안내가 나오고, 위치를 거절하면 각인 줄이 무드 태그 메뉴가 된다.

## 에러·빈 상태

권한 거부·날씨 실패처럼 콘텐츠를 보여줄 수 없는 상태는 `ContentUnavailableView` 로 안내하고 다음 행동을 제시한다.
