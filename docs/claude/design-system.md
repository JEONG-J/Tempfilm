# 디자인 시스템

> 핵심 요약은 `CLAUDE.md` 참고.

- 작성자: 제옹(euijjang97)

## 토큰

시안: `design/HANDOFF.md`. 코드 값은 `TempFilm/Sources/Views/Common/DesignTokens.swift` 한 곳에만 두고 이름으로 쓴다.

| 이름 | 값 | 쓰임 |
|------|----|------|
| `Color.ink` | #0E0C0B | 배경, 35mm 띠, 주 버튼 글자 |
| `Color.paper` | #F6F1E7 | 기본 글자, 폴라로이드 종이 |
| `Color.paperInk` | #2B2723 | 폴라로이드 각인 |
| `Color.amber` | #FF9A3C | 강조·주 버튼·35mm 각인 (`AccentColor` 와 같다) |
| `Color.textSecondary` / `textTertiary` | paper 70% / 50% | 보조 글자 |
| `Color.glassFill` / `glassFillStrong` | white 12% / 20% | 유리 아닌 트랙·버튼 채움 |
| `Color.surfaceSheet` / `surfaceCell` | #1B1816 / white 7% | 시트·셀 |
| `Color.surfaceCellOnMesh` | ink 62% | 밝은 메시 위 셀·계열 머리글 판 |
| `Color.hairline` | white 12% | 구분선, 스와치 원 테두리 |
| `Color.statusOn` | #5BD17A | 권한 허용 점 |
| `Spacing` | xs 4 · s 8 · m 12 · l 16 · xl 24 | 간격 |
| `Radius` | cut 4 · photo 12 · field 16 · tile 18 · cell 20 · card 24 | 모서리 |
| `Font.stamp(_:)` | SF Mono | 각인·숫자 |

날씨 무드 MeshGradient 9색은 `WeatherMood.colors`, 프리셋 스와치는 `FilmPreset.swatch` 에 있다.

### 필름 스와치

스와치는 토큰이 아니라 `FilmPreset.swatch` 데이터다(`FilmOptions.swift:101-116`). 두 색을 `topLeading → bottomTrailing`
대각 그라데이션으로 칠한다. 필름 바 아이콘(26), 필름 바 추천 줄(10), 시트 추천 행(20)의 원과 견본을 읽기 전 자리 채움에 쓴다.

| 계열 | 필름 | 시작색 | 끝색 |
|------|------|------|------|
| 맑은 날 | Warm Daylight | #FFC47A | #E0626B |
| 맑은 날 | Golden Hour | #FFB61F | #A63A1A |
| 맑은 날 | Summer Fade | #F4E4C1 | #9CCFB4 |
| 맑은 날 | Mono Tri-X | #F4F4F4 | #1A1A1A |
| 흐리고 젖은 날 | Rainy Cool | #B7C4D2 | #4A566B |
| 흐리고 젖은 날 | Cloudy Matte | #DCCBAE | #7A6F62 |
| 흐리고 젖은 날 | Snow Blue | #F2F7FF | #6FA3E0 |
| 흐리고 젖은 날 | Mono Soft | #E8E8E8 | #8C8C8C |
| 밤 | Night Cine 800 | #3DDBD9 | #FF4F8B |
| 밤 | Neon Teal | #2A1B5C | #19E6C1 |
| 밤 | Sodium Lamp | #FF7A1A | #1F1A33 |
| 밤 | Mono Night | #5E5E5E | #050505 |

스와치 원에는 `hairline` 테두리를 두른다. Mono Night·Sodium Lamp 처럼 어두운 끝이 있는 스와치가 판에 묻히지 않게 하려는 것이다
(`BottomAccessory.swift:116-124`). 계열마다 따로 강조색을 두지 않는다. 계열은 머리글의 심벌·이름·순서로 구분한다.

## 공용 컴포넌트

- `GlassSegmentedPicker` — 유리 썸이 `glassEffectID` 로 모핑하는 세그먼트. 지금은 컷 상세의 프레임 전환에 쓴다.
- `MeshBackground` — 날씨 무드 배경. 동작 줄이기면 멈춘다.
- `CutView` — `FilmRenderer` 로 프레임·각인을 입힌 컷. 화면·저장·공유가 같은 그림을 쓴다.
  같은 파일의 `PresetSampleView` 는 프리셋 견본을 `@MainActor` 캐시(`SampleCache`)에 담아 프리셋마다 한 번만 만든다.
- `EquipCapsule` — "장착"(`glassFillStrong`) / "장착됨"(`amber` 채움 + ink 체크) 캡슐. 필름 시트 추천 행과 필름 랩 행이 쓴다.
- `BottomAccessory`(필름 바) — `tabViewBottomAccessory` 내용. 아래 표.
- `FamilyHeader` — 필름 계열 머리글. 아래 표.
- `CoachBubble` — 첫 사용자 안내 말풍선. 아래 표.

### 필름 바 `BottomAccessory`

왼쪽 아이콘은 장착 필름의 스와치 원 26이고, 오른쪽 끝에 `chevron.up` 이 있다. 날씨 문구는 쓰지 않는다(카메라의 날씨 표시는 각인 줄 하나).

| 상태 | 글자 |
|------|------|
| 평소 | 한 줄 "{이름} · 오늘 {n}컷" `.footnote.weight(.semibold)`. 넘치면 `ViewThatFits` 로 두 줄: 이름 / "오늘 {n}컷" `.caption` `textSecondary` |
| 추천 있음 | 늘 두 줄. 1줄 이름 `.footnote.weight(.semibold)`, 2줄 추천 스와치 원 10 + `suggestionLead`(`textSecondary`) + 추천 이름(semibold), `.caption` |
| 현상 중 | `film` 아이콘 + 맥동하는 `safelight` 원, "현상 중…", 56×4 진행 막대(`glassFillStrong` 위 `amber`). chevron 없음 |

- 추천 이름은 `amber` 로 칠하지 않는다. `amber` 는 선택·장착됨의 뜻이라 아직 장착하지 않은 추천과 겹친다. 근거: `BottomAccessory.swift:82-114`.

### 계열 머리글 `FamilyHeader`

HStack `Spacing.s`: 계열 심벌(13 semibold) · `FilmFamily.label`(`.subheadline.weight(.semibold)`, `paper`) · 오늘이면 "오늘" 태그.

- 심벌: 맑은 날 `sun.max` · 흐리고 젖은 날 `cloud.rain` · 밤 `moon.stars`. 오늘 계열은 `amber`, 나머지 `textSecondary`.
- "오늘" 태그: `.caption.weight(.semibold)` `amber`, 배경 `amber` 18% 캡슐, 가로 `Spacing.s` · 세로 2.
- `onMesh: true`(필름 랩)이면 `surfaceCellOnMesh` 캡슐 판을 깐다(가로 `Spacing.m` · 세로 6). 밝은 메시 위 글자 대비를 위해서다.
- VoiceOver: `.isHeader`, 오늘이면 "{계열}, 오늘 날씨". 근거: `FamilyHeader.swift:29-54`.

### 안내 말풍선 `CoachBubble`

- 판 `surfaceSheet` 불투명, 모서리 `Radius.field`, 1pt `hairline` 테두리, 안쪽 `Spacing.m`. 아래 가운데에 12×6 꼬리.
- 글자 `.footnote.weight(.semibold)` `paper`, 왼쪽 정렬, 줄 수 제한 없음. 오른쪽 위 `xmark`(11 semibold, `textSecondary`)는 장식이고 말풍선 전체가 버튼이다.
- 유리를 쓰지 않는 이유: 사진 위에 뜨므로 밝은 장면에서도 글자 대비를 지켜야 한다.
- 카메라 화면은 뷰파인더 아래쪽 안에 두고, 나타날 때 opacity + 4pt 위로 오른다. 동작 줄이기면 `Motion.reduced` opacity만(`CameraScreen.swift:159-172`).
- VoiceOver: 라벨 = 문구, 힌트 "안내, 닫기". 근거: `CoachBubble.swift:27-56`.

### 각인 줄 `StampLine`

한 줄일 때 높이는 날씨 상태와 관계없이 30(글자 18 + 위아래 6)이다. 상태가 바뀌어도 뷰파인더 크기가 튀지 않는다.

| 날씨 상태 | 모양 |
|------|------|
| `ready` | 맥동 LED(amber 5) · 기온 `.stamp(15, weight: .semibold)` · 세부 `.stamp(12)`, 모두 `amber`. 판 없음, 표시 전용 |
| `loading` | 위와 같고 끝에 "날씨 읽는 중" `.caption` `textSecondary` |
| `denied` | `location.slash` · 무드 라벨(14 semibold `amber`) · 세부 `.stamp(12)` · `chevron.up.chevron.down`. `glassFill` 캡슐, 터치 높이 44, 시스템 `Menu` |
| `failed` | `denied` 와 같고 앞 아이콘만 `exclamationmark.circle` |

- 폭이 모자라면 `ViewThatFits` 로 세로 배치로 바꾼다. 자르지 않는다. 근거: `StampLine.swift:40-144`.

### 시작 카드 `WelcomeCard`

- 전체 화면 불투명 `ink` 위 방사 글로우(`Color.thermal(nil)` = `amber`, `safelight`). 번들 `SampleScene.jpg` 에 예시 각인
  ("우리 동네" · 12°C · 맑음 · 폴라로이드)을 입힌 `CutView` 를 −3° 기울여 보여 준다(VoiceOver 숨김).
- 제목 `.title2.bold()`, 본문 `.body`, 보조 `.footnote`, 모두 가운데 정렬. 넘치면 스크롤(`.scrollBounceBehavior(.basedOnSize)`).
- "시작하기"는 아래 고정, 높이 52, `.glassEffect(.regular.tint(.amber).interactive(), in: .capsule)`. 진행 중에는 `ProgressView` + "준비하는 중"으로 바뀌고 비활성.
  근거: `WelcomeCard.swift:27-118`.

### 촬영 옵션 버튼

글래스 원(기본 52, 화면 높이 560 미만이면 48) 안 `slider.horizontal.3` 20 medium. 플래시가 켜지면 우상단에 18 `amber` 원 + `bolt.fill`(ink) + 2pt `ink` 테두리 배지가
붙는다. 색만이 아니라 모양으로 켜짐을 알린다(`CameraScreen.swift:197-254`).

## 규칙

- UI 문구는 한국어.
- 글자가 잘리면 안 된다: 줄바꿈·`ViewThatFits`·스크롤로 해결하고 `lineLimit` 으로 숨기지 않는다.
- iPhone 전용·세로 고정. 가장 작은 기기(SE)와 큰 기기에서 기본 글자 크기로 확인한다.
- 시스템 컴포넌트 우선. Liquid Glass 는 콘텐츠 위의 탐색·조작에만 쓴다
  (`apple-frameworks/SwiftUI-Implementing-Liquid-Glass-Design.md`).
