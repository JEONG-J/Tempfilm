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

## 에러·빈 상태

권한 거부·날씨 실패처럼 콘텐츠를 보여줄 수 없는 상태는 `ContentUnavailableView` 로 안내하고 다음 행동을 제시한다.
