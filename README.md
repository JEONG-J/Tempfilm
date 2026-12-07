# 온도필름 (TempFilm)

촬영 순간의 동네 이름·기온·날씨·날짜가 필름 프레임 하단에 아날로그 감성으로 자동 각인되는 원탭 빈티지 필름 카메라.

- 카메라: 필름 프리셋 4종(Warm Daylight · Rainy Cool · Night Cine 800 · Mono Tri-X)을 실시간 미리보기로 보고 한 번에 찍는다.
- 현상소: 날짜별 필름 롤, 프레임(폴라로이드 · 35mm · 없음) 바꾸기, 한 줄 메모, 스토리 9:16 · 피드 4:5 공유.
- 필름 랩: 프리셋 장착, 프레임·비율 기본값, 위치를 못 쓸 때 각인할 무드 태그.

- iOS 26.0+ · iPhone · 세로 고정
- SwiftUI · `@Observable` · Swift 6 · Tuist

## 빌드

```bash
cd TempFilm
mise trust       # 최초 1회: mise.toml 신뢰
make bootstrap   # 최초 1회
# mise 없이 설치된 tuist 를 쓰려면: make build TUIST=<tuist 경로>
make build       # 시뮬레이터 빌드 (서명 팀 불필요)
make test
make open
```

## 폴더 구조

```
TempFilm/
├── Project.swift · Tuist.swift · Makefile · mise.toml · TempFilm.entitlements
├── Sources/
│   ├── App/        TempFilmApp(진입점·서비스 주입) · RootView(탭·액세서리·프리뷰) · DebugLaunch(DEBUG 실행 인자)
│   ├── Models/     Shot(SwiftData) · CutInfo(각인) · FilmOptions(프리셋·프레임·비율) · Weather(날씨·무드)
│   ├── Services/   CameraEngine · LiveCameraFeed · MockCameraFeed · FilmRenderer · FilmPreviewView(Metal)
│   │               LocationWeatherService · OpenMeteo · MockWeatherSource · PhotoLibrary · ExportedCut
│   └── Views/
│       ├── Camera/   CameraScreen · FilmDial · ShutterButton · WeatherBadge · ResultPreview
│       ├── Darkroom/ DarkroomScreen · CutDetailScreen
│       ├── Lab/      FilmLabScreen
│       ├── Sheets/   FilmSwapSheet · SettingsSheet
│       └── Common/   DesignTokens · MeshBackground · GlassSegmentedPicker · CutView · BottomAccessory
├── Resources/      Assets · PrivacyInfo.xcprivacy · SampleScene.jpg(필름 견본) · MockScenes/(DEBUG 전용)
└── Tests/          AppConfiguration · Stamp · WeatherCode · FilmRenderer
```

서명과 WeatherKit 설정은 [build-and-modules.md](docs/claude/build-and-modules.md), 코드 규약은 [CLAUDE.md](CLAUDE.md) 를 본다.
