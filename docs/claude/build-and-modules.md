# 빌드 · 프로젝트 구성

> 핵심 요약은 `CLAUDE.md` 참고.

- 작성자: 제옹(euijjang97)

## 구성

- 매니페스트: `TempFilm/Project.swift` (Tuist, 버전은 `TempFilm/mise.toml`)
- 타겟: `TempFilm`(앱) · `TempFilmTests`(단위 테스트, Swift Testing). 모듈 분리·외부 의존성 없음.
- `Sources/` · `Resources/` · `Tests/` 는 `buildableFolders` 라 파일을 넣으면 타겟에 포함된다.
- 빌드 설정·Info.plist 키는 `Project.swift` 에서만 바꾼다. Xcode UI 에서 바꾼 값은 generate 때 사라진다.

## 명령

`TempFilm/Makefile` — `bootstrap` · `generate` · `open` · `build` · `test` · `clean`.
`make test` 는 `TempFilm iPhone 17` 시뮬레이터가 없으면 만든다(`SIMULATOR=` 로 바꿀 수 있다).

## deprecated 가드

- `Project.swift` 의 Debug 설정 `OTHER_SWIFT_FLAGS = $(inherited) -Werror DeprecatedDeclaration` 이
  deprecated API 사용을 **Debug 빌드 에러**로 만든다. Release·다른 경고는 그대로다.
- 걸렸을 때: 메시지의 "Use …" 를 읽고 SDK 헤더로 확인한다
  (`xcrun --sdk iphonesimulator --show-sdk-path` 아래 `Headers` 에서 `API_DEPRECATED` 검색).
  `@available`·플래그로 경고를 숨기지 않는다. 대체 API 에 필요한 필드가 없으면 가장 가까운 대안을 고르고
  `shortcut:` 주석에 한계를 적는다.
- 고친 뒤 클린 빌드로 `warning:` 가 없는지 확인한다.
- 사례(`MKMapItem.placemark` → `shortAddress` 파싱 + 좌표 재요청 + 구 이름 폴백, 경계 오차 한계)와 일반 절차:
  SecondBrain `20_Notes/tech/Apple SDK deprecated 경고 대응과 빌드 가드.md`

## 서명

- 시뮬레이터 빌드는 팀 없이 된다(`DEVELOPMENT_TEAM` 기본값 빈 문자열).
- 실기기·아카이브: `TUIST_DEVELOPMENT_TEAM=<팀 ID> make open`

## WeatherKit entitlement

- 파일: `TempFilm/TempFilm.entitlements` (`com.apple.developer.weatherkit`)
- 연결: `Project.swift` 앱 타겟의 `entitlements: .file(path:)` → `CODE_SIGN_ENTITLEMENTS`
- 시뮬레이터: 팀 없이 빌드된다. 다만 실제 날씨 호출은 실패하므로 Mock 제공자를 쓴다.
- 실제 날씨: 유료 Apple Developer 팀에서 App ID `com.app.tempfilm` 을 등록하고
  WeatherKit 을 Capabilities 와 App Services 양쪽에서 켠다.
- 무료(개인) 팀은 WeatherKit 을 서명할 수 없다. 실기기에 올리려면 `Project.swift` 의 `entitlements` 줄을
  잠시 빼고 generate 한다.
- WeatherKit 데이터를 화면에 보여 주면 Apple Weather 출처 표시(`WeatherAttribution`)가 필수다.
