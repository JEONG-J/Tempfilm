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
| `Color.hairline` | white 12% | 구분선 |
| `Color.statusOn` | #5BD17A | 권한 허용 점 |
| `Spacing` | xs 4 · s 8 · m 12 · l 16 · xl 24 | 간격 |
| `Radius` | cut 4 · photo 12 · field 16 · tile 18 · cell 20 · card 24 | 모서리 |
| `Font.stamp(_:)` | SF Mono | 각인·숫자 |

날씨 무드 MeshGradient 9색은 `WeatherMood.colors`, 프리셋 스와치는 `FilmPreset.swatch` 에 있다.

## 공용 컴포넌트

- `GlassSegmentedPicker` — 유리 썸이 `glassEffectID` 로 모핑하는 세그먼트(프레임·비율).
- `MeshBackground` — 날씨 무드 배경. 동작 줄이기면 멈춘다.
- `CutView` — `FilmRenderer` 로 프레임·각인을 입힌 컷. 화면·저장·공유가 같은 그림을 쓴다.
- `BottomAccessory` — `tabViewBottomAccessory` 내용. 좁으면 `ViewThatFits` 로 두 줄.

## 규칙

- UI 문구는 한국어.
- 글자가 잘리면 안 된다: 줄바꿈·`ViewThatFits`·스크롤로 해결하고 `lineLimit` 으로 숨기지 않는다.
- iPhone 전용·세로 고정. 가장 작은 기기(SE)와 큰 기기에서 기본 글자 크기로 확인한다.
- 시스템 컴포넌트 우선. Liquid Glass 는 콘텐츠 위의 탐색·조작에만 쓴다
  (`apple-frameworks/SwiftUI-Implementing-Liquid-Glass-Design.md`).
