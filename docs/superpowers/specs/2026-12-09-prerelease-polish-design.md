# 출시 전 보완 3건 설계 명세 — 2026-12-09

- 작성: 제옹(euijjang97) · 2026-12-09
- 상태: 설계 확정 대기 (8절 열린 질문 2건)
- 기준 문서: `CLAUDE.md` · `docs/claude/architecture.md` · `docs/claude/design-system.md` ·
  `docs/superpowers/specs/2026-12-09-camera-simplify-film-expansion-design.md`
- 범위: 설계만 다룬다. 코드는 이 문서를 근거로 `jeong-ios-dev` 가 구현한다.

---

## 0. 현황 검증

요청서에 적힌 전제를 코드와 대조했다. 아래 표의 "확인 결과"를 기준으로 설계한다.

| 전달받은 내용 | 확인 결과 | 근거 |
|---|---|---|
| "CameraEngine 프로토콜"을 바꾼다 | 프로토콜 이름은 `CameraFeed` 다. `CameraEngine` 은 `@MainActor @Observable` 최종 클래스이고, 장치 구현은 `LiveCameraFeed`·`MockCameraFeed` 두 개다. 테스트용 가짜 feed 는 없다 | `Services/CameraEngine.swift:21-25` · `:41-` |
| 동네를 빼면 각인 레이아웃이 깨질 수 있다 | `CutInfo.stampDetailLines` 에 동네가 없을 때의 분기가 이미 있다. 날씨가 있으면 `[날씨, 날짜]` 두 줄이 그대로 나와서 줄 수도 높이도 같다. 이 분기는 `StampTests` 의 눈 케이스로 이미 검증된다 | `Models/CutInfo.swift` `stampDetailLines` · `Tests/StampTests.swift` |
| 동네는 각인에만 나온다 | 각인 말고도 **현상소 롤 제목**(`DarkroomScreen.swift:195`), **컷 상세 제목**(`CutDetailScreen.swift:26`), **현상소 컷 VoiceOver 라벨**(`DarkroomScreen.swift:187`)에 동네가 들어간다. 설정 "현재 위치"(`SettingsSheet.swift:161`)와 필름 교체 시트의 날씨 요약(`FilmSwapSheet.swift:150-175`)에도 보인다 | 각 줄 |
| 내보낸 사진에 위치가 남을 수 있다 | 내보내기 JPEG 에는 위치가 없다. `jpegData` 가 품질 옵션 하나로 `CGImageDestination` 을 만들어 EXIF·GPS 를 쓰지 않고, `PhotoLibrary.save` 도 `PHAssetCreationRequest` 에 location 을 넣지 않는다. 동네는 **각인 글자로만** 밖으로 나간다(코드 근거, 실기기에서 메타데이터를 열어 보는 확인은 하지 않았다) | `Services/FilmRenderer.swift` `jpegData` · `Services/PhotoLibrary.swift` |
| 자동 저장 기본값을 한 곳에서 바꾼다 | `@AppStorage(StorageKey.autoSave) … = false` 선언이 **두 곳**에 있다. `@AppStorage` 의 기본값은 선언마다 따로라서 둘 다 바꿔야 한다 | `ResultPreview.swift:20` · `SettingsSheet.swift:18` |
| 자동 저장이 거부되면 알림이 한 번 뜬다 | 자동 저장은 `ResultPreview` 의 `.task` 에서 컷마다 돈다(`:69-71`). 권한이 거부돼 있으면 `PHPhotoLibrary.requestAuthorization(for: .addOnly)` 가 묻지 않고 바로 `.denied` 를 돌려주므로, 지금 코드 그대로 기본값만 켜면 **찍을 때마다** "사진 앱에 저장하지 못했어요" 알림이 뜬다 | `ResultPreview.swift:250-264` · `PhotoLibrary.swift` `save` |
| 기존 UserDefaults 이전이 필요한가 | `MARKETING_VERSION 1.0.0`·`CURRENT_PROJECT_VERSION 1` 이고 커밋은 10개다. 배포 기록은 저장소에 없다. 새로 설치하면 `autoSave` 키가 없으므로 새 기본값이 바로 적용된다. 개발 기기처럼 설정에서 한 번이라도 토글한 기기는 그 값이 남는다. **이전 코드는 두지 않는다** | `Project.swift:16-17` · `git log` |
| 줌 2× 가 광학인지 판단해야 한다 | 지금 카메라는 `AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)` 이고, 장치를 지역 변수로만 들고 저장하지 않는다. 가상 장치(듀얼·트리플)가 아니므로 렌즈 전환은 일어나지 않는다 | `Services/LiveCameraFeed.swift` `configure()` |

---

## 1. 의도 · 비목표

### 1.1 의도

출시 전에 사용자가 바로 부딪힐 세 가지를 메운다.

- **G1 동네 이름 숨기기**: 집 근처에서 찍은 컷을 공유할 때 사는 동네가 사진에 새겨지지 않게 한다.
  설정 토글 하나로 끄고 켠다. 끄면 기온·날씨·날짜는 그대로 남는다.
- **G2 줌·초점**: 뷰파인더를 탭하면 그 지점에 초점과 노출을 맞춘다. 1×/2× 캡슐로 줌을 바꾼다.
  프리뷰와 촬영 결과는 같은 화각이어야 한다.
- **G3 자동 저장 기본 켜기**: 찍은 컷이 사진 앱에 바로 들어가는 것을 기본 동작으로 한다.

### 1.2 비목표

- 컷마다 동네를 따로 켜고 끄기, 동네 이름 직접 고치기.
- 핀치 줌, 0.5×(초광각), 3×·5×(망원) 렌즈 전환, 줌 값 기억(앱을 다시 켜면 1×).
- 전면 카메라.
- 수동 초점·노출 슬라이더, 초점 고정(AE/AF Lock) 길게 누르기.
- 자동 저장할 앨범 지정, 사진 앱 전체 접근 권한.

### 1.3 지키는 선

- `@Observable` MV 구조를 따르고 ViewModel 은 두지 않는다. View 는 AVFoundation·Photos 를 직접 부르지 않는다.
- 외부 의존성은 추가하지 않는다. Swift 6 언어 모드로 Debug `-Werror DeprecatedDeclaration` 을 통과해야 한다.
- 새 문구는 한국어로 쓰고 줄바꿈을 허용한다. `lineLimit`·말줄임은 쓰지 않는다. SE 에서 기본 글자 크기로 캡처해 잘림이 없는지 본다.
- 시뮬레이터(Mock 카메라·날씨)에서 세 기능의 화면 흐름이 모두 돌아야 한다.

---

## 2. 동네 이름 각인 토글 (G1)

### 2.1 결정

- 설정 키 `StorageKey.stampsNeighborhood` (Bool, 기본 `true`) 하나를 둔다. 앱 전체에 한 번만 적용된다.
- **저장은 그대로, 보여 줄 때만 뺀다.** `Shot.neighborhood` 와 촬영 시점 `CutInfo` 는 지금처럼 동네를 담아 저장한다.
  화면에 그리거나 내보내기 직전에만 `CutInfo` 에서 동네를 지운다. 그래서 토글을 다시 켜면 동네가 돌아온다.
- **이미 찍은 컷에도 적용한다.** 원본 파일에는 프레임 없이 필터만 입혀 저장하고(`Shot.swift` 주석,
  2026-12-07 명세), 각인은 표시하거나 내보낼 때 그린다. 그러니 같은 컷이 화면마다 다르게 보이지 않으려면 모든 컷에 똑같이
  적용해야 맞다. 이미 사진 앱에 저장했거나 공유한 사본은 앱이 바꿀 수 없다. 이 내용을 설정 footer 에 적는다.
- **숨기는 곳은 "컷과 컷 제목"이다.** 각인, 현상소 롤 제목, 컷 상세 제목, 컷 VoiceOver 라벨에서 뺀다.
  위치·날씨 **상태**를 보여 주는 설정 "현재 위치"와 필름 교체 시트의 날씨 요약은 그대로 둔다. 사용자가 위치가 제대로 잡혔는지 확인하는 자리이고 사진 밖으로 나가지 않기 때문이다.

### 2.2 모델 — `CutInfo` 에 함수 하나

`Models/CutInfo.swift` 에 추가:

```swift
/// 설정에서 동네 각인을 끈 경우 동네를 지운 사본. 저장된 값은 건드리지 않는다.
func showingNeighborhood(_ isShown: Bool) -> CutInfo {
    guard !isShown else { return self }
    var info = self
    info.neighborhood = nil
    return info
}
```

`neighborhood` 는 이미 `var` 다(`CutInfo.swift:16`). 이 타입은 값 타입이고 `Sendable` 은 유지된다.
문자열 조립(`stampHero`·`stampDetailLines`·`stampLine`)은 고치지 않는다. 기존 분기가 그대로 동작한다.

### 2.3 네 가지 조합 (각인 결과)

예시는 2026-12-09, 맑음, 12°C, 창천동 기준이다. "날씨 없음"은 위치나 날씨를 못 읽어서 사용자가 무드 태그로 찍은 경우다.

| 날씨 | 토글 | `stampHero` | `stampDetailLines` | `stampLine` (VoiceOver·한 줄) |
|---|---|---|---|---|
| 있음 | 켬 | `12°C` | `["창천동", "맑음 · 2026.12.09"]` | `12°C · 창천동 · 맑음 · 2026.12.09` |
| 있음 | 끔 | `12°C` | `["맑음", "2026.12.09"]` | `12°C · 맑음 · 2026.12.09` |
| 없음 | 켬 | `밤 산책`(무드) | `["2026.12.09"]` | `밤 산책 · 2026.12.09` |
| 없음 | 끔 | `밤 산책`(무드) | `["2026.12.09"]` | `밤 산책 · 2026.12.09` |

- 날씨가 없으면 토글과 상관없이 동네가 나오지 않는다. `hasTemperature == false` 이면 날짜만 나오고, 스냅샷이 없으면 `neighborhood` 도 `nil` 이다.
- 날씨가 있으면 끄고 켜도 줄 수가 2줄로 같다. 프레임 띠 높이(`FilmRenderer.framed` 의 `StampBlock`, 폴라로이드 하단 띠)와
  카메라 화면 `StampLine` 의 높이가 바뀌지 않으므로 레이아웃 이동이 없다. 줄 길이는 짧아지기만 하므로 잘림 위험도 늘지 않는다.
- 날씨가 "있음"이어도 동네 이름을 못 읽은 경우(`neighborhood == nil`)는 지금도 토글을 끈 경우와 똑같이 보인다.

### 2.4 적용 지점

모든 화면이 `@AppStorage(StorageKey.stampsNeighborhood) private var stampsNeighborhood = true` 를 직접 읽는다.
기본값 `true` 는 선언마다 같아야 한다(0절 자동 저장 사례와 같은 함정이다).

| 파일 | 바꿀 곳 | 내용 |
|---|---|---|
| `Models/FilmOptions.swift` | `enum StorageKey` | `static let stampsNeighborhood = "stampsNeighborhood"` 추가 |
| `Models/CutInfo.swift` | 새 함수 | 2.2 |
| `Views/Camera/CameraScreen.swift` | `:62` `StampLine(info: currentInfo)` | `StampLine(info: currentInfo.showingNeighborhood(stampsNeighborhood))`. **`currentInfo` 자체와 `shoot()`·`storeUnsavedCut()`(`:297`)이 Shot 에 넣는 값은 바꾸지 않는다** — 저장은 동네를 포함해야 한다 |
| `Views/Camera/ResultPreview.swift` | `:42` `:179` `:205` `:255` 의 `shot.info` | `private var info: CutInfo { shot.info.showingNeighborhood(stampsNeighborhood) }` 를 두고 네 곳을 `info` 로 바꾼다. `:29` `glow` 는 기온만 쓰므로 그대로 둔다 |
| `Views/Darkroom/CutDetailScreen.swift` | `:26` 제목, `:34` `:141` `:158` | 같은 계산 프로퍼티 `info` 를 두고 세 곳을 바꾼다. 제목은 `stampsNeighborhood ? shot.neighborhood.map {…} ?? day : day`. `:55` `MeshBackground(mood:)` 는 그대로 둔다 |
| `Views/Darkroom/DarkroomScreen.swift` | `:183` `:187` 컷 셀, `:195` `rollTitle` | 셀은 `shot.info.showingNeighborhood(stampsNeighborhood)` 를 한 번 만들어 `CutView` 와 접근성 라벨에 같이 쓴다. `rollTitle` 은 꺼져 있으면 `title` 만 돌려준다 |
| `Views/Sheets/SettingsSheet.swift` | 새 Section | 2.5 |

`CutView` 는 `.task(id: Request(fileURL:info:))` 로 다시 그리므로(`CutView.swift`) 토글을 바꾸면 현상소 화면이 바로 갱신된다.
`ExportedCut`·`FilmRenderer.export` 는 넘겨받은 `info` 를 그대로 쓴다. 그래서 공유·저장도 위 표의 지점만 바꾸면 따라온다.

`DebugLaunch.seed`, `WelcomeCard.sample`("우리 동네" 견본), `importPhoto`(동네 없이 만든다)는 바꾸지 않는다.
시작 카드 견본은 토글을 켠 기본 상태를 보여 주는 홍보 이미지라서 그대로 둔다.

### 2.5 설정 화면

`SettingsSheet.swift` 의 "위치·날씨" Section(`:38-63`) 바로 아래, "권한" 위에 Section 을 하나 추가한다.

```swift
Section {
    Toggle(isOn: $stampsNeighborhood) {
        infoLabel("동네 이름 각인", symbol: "mappin.and.ellipse")
    }
} header: {
    Text("각인")
} footer: {
    Text("끄면 기온·날씨·날짜만 새겨요. 이미 찍은 컷에도 바로 적용되고, 다시 켜면 동네가 돌아와요. 사진 앱에 이미 저장했거나 공유한 사진은 바뀌지 않아요.")
}
```

- footer 는 여러 줄로 감싸서 보여 준다. `lineLimit` 은 쓰지 않는다.
- 심볼 `mappin.and.ellipse` 는 SF Symbols 앱에서 iOS 26 사용 가능 여부를 확인하고 쓴다. 확인하지 못하면 `mappin` 을 쓴다.

### 2.6 검증

**단위 테스트** (`Tests/StampTests.swift` 에 추가)

| 테스트 | 막는 것 |
|---|---|
| `showingNeighborhood(false)` 로 2.3 표의 네 조합에서 나오는 `stampHero`·`stampDetailLines`·`stampLine` | 토글을 끄면 동네가 남거나 날씨가 함께 사라지는 회귀 |
| `showingNeighborhood(true)` 가 원래 값과 `==` | 켠 상태에서 값이 바뀌는 회귀 |
| 원본 `CutInfo` 의 `neighborhood` 가 호출 뒤에도 그대로 | 저장 값이 지워지는 회귀(값 타입이라 당연하지만 의도를 고정한다) |

`Tests/FilmRendererTests.swift` 에 추가한다. 동네가 있는 `info` 와 `showingNeighborhood(false)` 한 `info` 로 `framed(…, style: .polaroid)`
결과를 만들고 **이미지 크기가 같은지** 확인한다. 각인 줄 수가 바뀌어 띠 높이가 달라지는 회귀를 막는다.

**DEBUG 캡처**: 코드를 새로 쓰지 않는다. `@AppStorage` 는 실행 인자로 덮어쓸 수 있으니
(`-hasStarted NO` 와 같은 방식) `-stampsNeighborhood NO` 로 띄운다. 요청서의 `-hideNeighborhood` 는 만들지 않는다.

```bash
# 카메라 각인 줄
-hasStarted YES -coachStep done -stampsNeighborhood NO
# 결과 미리보기·현상소·상세
-hasStarted YES -coachStep done -stampsNeighborhood NO -showResult
-hasStarted YES -coachStep done -stampsNeighborhood NO -seedSampleShots -tab darkroom
-hasStarted YES -coachStep done -stampsNeighborhood NO -seedSampleShots -showDetail
# 설정 토글과 footer 줄바꿈
-hasStarted YES -coachStep done -showSettings
```

SE(3세대)와 iPhone 17 Pro Max 시뮬레이터에서 기본 글자 크기로 캡처해 footer 가 잘리지 않는지 본다.
인자로 준 값은 앱 안에서 토글해도 다시 인자 값으로 읽힌다. 그래서 끄고 켜는 즉시 갱신은 인자 없이 띄운 상태에서 수동으로 확인한다.

**미검증(실기기)**: 사진 앱에 저장한 JPEG 정보 패널에 위치가 없는지는 실기기에서 확인한다.

---

## 3. 탭 초점·노출과 1×/2× 줌 (G2)

### 3.1 결정

- **렌즈는 지금처럼 광각 하나만 쓴다.** 2× 는 `AVCaptureDevice.videoZoomFactor = 2` 로 만드는 **센서 중앙 크롭(디지털)** 이다.
  - 헤더에 따르면 `videoZoomFactor` 는 "a centered crop of the image buffer"를 모든 출력에 적용한다
    (`AVCaptureDevice.h` `videoZoomFactor`, iPhoneOS 27.2 SDK). 그래서 프리뷰(`AVCaptureVideoDataOutput`)와
    촬영(`AVCapturePhotoOutput`)이 자동으로 같은 화각이 된다. 요청서의 "프리뷰·촬영 같은 줌" 조건을 이 방식이 구조적으로 만족한다.
  - 가상 장치(`builtInDualWideCamera`·`builtInTripleCamera`)로 바꾸지 않는다. 바꾸면 1× 의 의미가 0.5× 기준으로 바뀌고,
    렌즈 전환 시점에 색과 노이즈가 튀고, 장치 종류마다 분기가 생긴다. 바꾸지 않는 이유는 하나 더 있다. 결과물은 `developedLongEdge = 2400` 으로
    줄여 저장한다. 12MP 센서를 2× 크롭하면 긴 변이 2016px 이라 2400 까지 조금만 늘리면 되고, 필름 필터와 그레인 아래에서는 차이가 작다.
  - 48MP 센서 기기는 `secondaryNativeResolutionZoomFactors`(iOS 16+, 헤더 `:3717-3724`)에 2.0 이 있으면 업샘플 없는 2× 가 나올 수 있다.
    지금 `.photo` 프리셋에서 그 모드가 켜지는지는 **미검증**이다. 이 값으로 분기하지는 않는다.
  - 쓰지 않는 API: `dualCameraSwitchOverVideoZoomFactor` 는 deprecated 다(헤더 `:2130`). `rampToVideoZoomFactor` 도 쓰지 않는다.
    줌이 램프되는 도중에 셔터를 누르면 프리뷰와 결과가 어긋날 수 있어서 즉시 적용한다.
- **2× 를 못 하는 경우의 대비**: `maxAvailableVideoZoomFactor`(헤더 `:2395-2404`)가 2 미만이면 2× 를 빼고 캡슐을 숨긴다.
  이 값은 시스템 압력이나 깊이 전달 때문에 실행 중에도 줄 수 있다. 그래서 시작할 때 한 번 판정하고, 줌을 적용할 때마다 실제로 적용된 값을 다시 받아 맞춘다(3.3).
- **초점·노출**: 탭한 지점을 `focusPointOfInterest`·`exposurePointOfInterest` 에 넣는다. 이어서 `.autoFocus`·`.autoExpose`
  (한 번 맞추고 고정)로 바꾸고 `isSubjectAreaChangeMonitoringEnabled = true` 를 켠다. `subjectAreaDidChangeNotification` 이 오면
  가운데 연속 초점·노출(`.continuousAutoFocus`·`.continuousAutoExposure`, 점 `(0.5, 0.5)`)로 되돌린다. Apple AVCam 샘플과 같은 패턴이다.
  각 설정은 `isFocusPointOfInterestSupported`·`isFocusModeSupported(_:)` 류로 지원 여부를 먼저 확인한다.
- **줌은 기억하지 않는다.** `CameraEngine` 에 있는 앱 실행 동안의 상태다. 탭을 오가도 유지되고 앱을 다시 켜면 1× 로 시작한다.

### 3.2 새 타입 — `ZoomLevel`

`Services/CameraEngine.swift` 에 둔다. 카메라 상태 타입(`CameraStatus`)과 같은 파일이다.

```swift
/// 뷰파인더 줌. 광각 렌즈 하나의 센서 중앙 크롭이다(렌즈 전환 없음).
enum ZoomLevel: CGFloat, CaseIterable, Sendable {
    case one = 1
    case two = 2

    var label: String { self == .one ? "1×" : "2×" }
    var accessibilityLabel: String { self == .one ? "줌 1배" : "줌 2배" }

    /// 장치가 낼 수 있는 최대 배율로 고를 수 있는 단계. 2 미만이면 1×만 남는다.
    static func available(maxFactor: CGFloat) -> [ZoomLevel] {
        allCases.filter { $0.rawValue <= maxFactor }
    }
}
```

### 3.3 서비스 — `CameraFeed` 프로토콜과 `CameraEngine`

**`CameraFeed` 에 세 메서드를 추가한다** (`CameraEngine.swift:21-25`):

```swift
protocol CameraFeed: Sendable {
    func start(frames: FrameStore) async -> CameraStatus
    func stop() async
    func capturePhoto(flash: Bool) async throws -> CIImage
    /// 지금 낼 수 있는 최대 줌 배율. 시작 전이면 1.
    func maxZoomFactor() async -> CGFloat
    /// 줌을 적용하고 실제로 적용된(최대값으로 잘린) 배율을 돌려준다.
    func setZoom(_ factor: CGFloat) async -> CGFloat
    /// 장치 좌표(가로 센서 기준 0...1)의 한 점에 초점·노출을 한 번 맞춘다.
    func focus(at devicePoint: CGPoint) async
}
```

넘나드는 값은 `CGFloat`·`CGPoint` 뿐이고 모두 `Sendable` 이다. 프로토콜 기본 구현(extension)은 두지 않는다.
구현은 둘뿐이고, 둘 다 실제로 이 동작을 해야 하기 때문이다.

**`CameraEngine` 추가 사항** (`@MainActor @Observable` 은 그대로):

```swift
private(set) var zoom: ZoomLevel = .one
private(set) var zoomLevels: [ZoomLevel] = [.one]

func setZoom(_ level: ZoomLevel) async
func focus(at viewPoint: CGPoint, in viewSize: CGSize) async

/// 뷰파인더 좌표 → 장치 좌표. 프리뷰의 aspect-fill 중앙 크롭을 되돌린 뒤 세로 화면을 가로 센서 좌표로 돌린다.
nonisolated static func devicePoint(
    viewPoint: CGPoint, viewSize: CGSize, frameSize: CGSize
) -> CGPoint
```

- `start()` 는 `feed.start` 가 `.running` 을 돌려주면 이어서 `zoomLevels = ZoomLevel.available(maxFactor: await feed.maxZoomFactor())`
  를 계산한다. `zoom` 이 `zoomLevels` 에 있으면 `await feed.setZoom(zoom.rawValue)` 로 다시 적용하고, 없으면 `.one` 으로 되돌린다.
  다른 탭에 갔다 오면 `stop`/`start` 를 거치는데, 이때도 화면 캡슐과 장치 배율이 어긋나지 않게 하려는 것이다.
- `setZoom(_:)`: `status == .running` 이 아니면 무시한다. 순서는 `let applied = await feed.setZoom(level.rawValue)` →
  `zoom = ZoomLevel(rawValue: applied) ?? .one` 이다. `applied < level.rawValue` 이면 이 시점에 최대값이 줄었다는 뜻이므로
  `zoomLevels = ZoomLevel.available(maxFactor: applied)` 로 줄인다. 2× 가 사라지면 캡슐도 함께 사라진다.
- `focus(at:in:)`: `status == .running` 이고 `frames.current` 가 있을 때만 동작한다. `devicePoint` 로 바꿔 `await feed.focus(at:)` 를 부른다.
- `devicePoint` 계산 (뷰 좌표는 SwiftUI `.local`, 왼쪽 위 원점):
  1. `scale = max(viewW / frameW, viewH / frameH)` — `FilmPreviewView.swift:69` 와 같은 식이다.
  2. `fx = (x - (viewW - frameW·scale) / 2) / (frameW·scale)`, `fy = (y - (viewH - frameH·scale) / 2) / (frameH·scale)`.
     둘 다 `0...1` 로 자른다. 이 값은 세로 프레임 기준의 정규화 좌표다. 프레임은 `videoRotationAngle = 90` 으로 세로로 들어온다.
  3. 장치 좌표 = `CGPoint(x: fy, y: 1 - fx)`. 장치 좌표는 "회전하지 않은(가로, 홈 버튼 오른쪽) 사진의 왼쪽 위가 (0,0)"이다
     (`AVCaptureVideoPreviewLayer.h:148`). **회전 방향은 실기기 미검증**이다. 실기기에서 반대로 나오면 `(1 - fy, fx)` 로 바꾸고 테스트 기대값도 같이 고친다.
  - 줌 2× 상태에서 장치 POI 가 크롭된 화면 기준인지 센서 전체 기준인지는 헤더에 적혀 있지 않다. 실험 E1(3.8)로 정한다.
    센서 전체 기준으로 확인되면 3단계 뒤에 `p = 0.5 + (p - 0.5) / factor` 를 한 줄 더한다.

### 3.4 장치 구현

**`LiveCameraFeed`**

- `configure()` 에서 만든 `AVCaptureDevice` 를 `private var device: AVCaptureDevice?` 에 저장한다. `isConfigured` 처럼 `sessionQueue` 에서만 접근한다.
  클래스는 이미 `@unchecked Sendable` 이고 큐로 직렬화하므로 같은 규칙을 따른다.
- 세 메서드 모두 기존 `start`/`stop` 과 같은 방식으로 `withCheckedContinuation` 안에서 `sessionQueue.async` 로 실행한다.
  - `maxZoomFactor()` → `device?.maxAvailableVideoZoomFactor ?? 1`.
  - `setZoom(_:)` → `lockForConfiguration()` 을 하고 `videoZoomFactor = min(max(factor, device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor)`
    를 적용한 다음 `unlockForConfiguration()` 한다. 반환값은 `device.videoZoomFactor` 다. lock 이 실패하면 현재 `videoZoomFactor` 를 그대로 돌려준다.
  - `focus(at:)` → lock 한다. 지원하면 `focusPointOfInterest`·`focusMode = .autoFocus` 를, 지원하면 `exposurePointOfInterest`·`exposureMode = .autoExpose` 를
    넣는다. 이어서 `isSubjectAreaChangeMonitoringEnabled = true` 를 켜고 unlock 한다.
- `configure()` 끝에 `NotificationCenter.default.addObserver(forName: AVCaptureDevice.subjectAreaDidChangeNotification, object: device, queue: nil)`
  를 한 번 등록한다. 클로저는 `[weak self]` 로 잡고 `sessionQueue.async` 안에서 `resetFocus()` 를 부른다. `resetFocus()` 는 점을 `(0.5, 0.5)` 로 되돌리고
  연속 모드로 바꾼 뒤 모니터링을 끈다. 옵저버 토큰은 프로퍼티에 들고 있는다. 이 feed 는 앱이 켜져 있는 동안 계속 살아 있으므로 해제 코드는 두지 않는다.
- 촬영 경로(`capturePhoto`)는 바꾸지 않는다. 줌은 장치 수준에서 이미 적용돼 있다.

**`MockCameraFeed`** (`#if DEBUG`)

- `private let zoomFactor = Mutex<CGFloat>(1)` 을 추가한다.
- 순수 함수를 하나 둔다(테스트 대상):
  ```swift
  /// 가운데를 1/factor 만큼 잘라 원점을 0 으로 옮긴다. 실기기 videoZoomFactor 의 중앙 크롭을 흉내 낸다.
  static func zoomed(_ image: CIImage, factor: CGFloat) -> CIImage
  ```
  업스케일은 하지 않는다. 프리뷰는 aspect-fill 로 다시 채우고, `develop` 은 비율 크롭 뒤 2400 으로 줄이므로 결과 화각은 같다.
- `start`·`capturePhoto`·다음 장면 `update` 에서 장면을 넘기는 세 곳 모두 `Self.zoomed(scene, factor:)` 를 거친다.
- `maxZoomFactor()` → `2`. `setZoom(_:)` → 값을 저장하고 `frames` 에 현재 장면을 다시 `update` 한 뒤 값을 돌려준다.
  `focus(at:)` 는 아무것도 하지 않는다. 시뮬레이터에서는 초점 사각형 UI 만 확인한다.

### 3.5 화면 — `CameraScreen` 과 `FocusSquare`

**탭 초점** (`viewfinder`, `CameraScreen.swift:103-126`)

- 상태: `@State private var focusMark: CGPoint?` 와 `@State private var focusTaps = 0`(같은 자리를 다시 탭해도 애니메이션을 처음부터 다시 돌리기 위한 값).
- `ZStack` 의 `FilmPreviewView` 분기에 `.onTapGesture(coordinateSpace: .local) { point in … }` 를 붙인다. 뷰 크기는
  `.onGeometryChange(for: CGSize.self) { $0.size }` 로 `@State private var viewfinderSize` 에 들고 있는다.
  탭하면 `focusMark = point`, `focusTaps += 1`, `Task { await camera.focus(at: point, in: viewfinderSize) }` 를 실행한다.
  `camera.status != .running` 일 때는 무시한다.
- 오버레이 순서는 `ShutterLeak` 다음, `coachOverlay` 앞에 `focusOverlay` 를 둔다. 초점 사각형이 말풍선을 덮지 않게 하려는 순서다.
- 새 파일 `Views/Camera/FocusSquare.swift`:
  ```swift
  /// 탭한 초점 위치 표시. 부모가 위치와 사라지는 시점을 정한다.
  struct FocusSquare: View {
      let reducesMotion: Bool
  }
  ```
  한 변 72pt 의 둥근 사각형(`Radius` 토큰 중 가장 작은 값)이고, `Color.amber` 1.5pt 선이다. 나타날 때 1.25 에서 1.0 으로 줄어든다(`.snappy`).
  모션 줄이기를 켜면 크기 변화 없이 투명도만 바꾼다. `.allowsHitTesting(false)` 와 `.accessibilityHidden(true)` 를 건다.
- 사라짐: `.task(id: focusTaps)` 안에서 `try? await Task.sleep(for: .seconds(1))` 뒤에 `withAnimation(.easeOut(duration: 0.3)) { focusMark = nil }` 를 실행한다.
  다시 탭하면 task 가 취소되고 새로 시작되므로 타이머를 따로 관리하지 않는다.
- 위치: `.position(focusMark)` 를 쓰고 뷰파인더 안에서만 보인다(이미 `clipShape` 가 있다). 가장자리를 탭하면 사각형이 일부 잘려 보이는데, 의도한 동작이다.

**줌 캡슐**

- 기존 `GlassSegmentedPicker`(`Views/Common/GlassSegmentedPicker.swift`)를 그대로 쓴다. 새 컴포넌트는 만들지 않는다.
  ```swift
  GlassSegmentedPicker(
      options: camera.zoomLevels,
      selection: Binding(get: { camera.zoom }, set: { level in Task { await camera.setZoom(level) } }),
      title: \.label
  )
  .fixedSize()
  ```
  `fixedSize()` 를 붙이면 `EqualWidthRow` 의 이상적 너비가 "가장 긴 칸 × 2"가 되어 캡슐이 내용 크기로 줄어든다.
  VoiceOver 는 `ZoomLevel.accessibilityLabel` 을 각 칸 라벨로 읽게 한다. 필요하면 `GlassSegmentedPicker` 에
  `var accessibilityTitle: ((Value) -> String)? = nil` 매개변수를 추가한다. 기본값을 두므로 기존 호출부는 바꾸지 않는다.
- 위치는 뷰파인더 **아래 가장자리 가운데**이고 바닥에서 `Spacing.m` 위다. 피사체가 놓이는 중앙과 위쪽 2/3 는 비워 둔다.
  셔터와 가까운 곳이라 엄지가 바로 닿는다.
- 보이는 조건은 `camera.status == .running && camera.zoomLevels.count > 1 && coachMessage == nil` 이다.
  **말풍선이 떠 있는 동안에는 숨긴다.** 말풍선 꼬리가 아래 각인 줄을 가리키는데, 같은 아래 가장자리에 캡슐이 있으면 꼬리가 캡슐을 가리키는 것처럼 보인다.
  말풍선은 첫 실행의 두 단계에만 뜨므로 숨겨지는 시간은 짧다. 숨겨져 있는 동안 배율은 그대로 유지된다.
  나타나고 사라질 때는 `coachOverlay` 와 같은 `.opacity` 트랜지션을 쓰고, 모션 줄이기를 켜면 `Motion.reduced` 를 쓴다.
- 구현은 `coachOverlay` 를 `bottomOverlay` 하나로 바꾸는 방식이다. `ZStack` 안에서 말풍선이 있으면 말풍선을, 없고 조건이 맞으면 캡슐을 보여 준다.
  둘이 같은 자리를 번갈아 쓰기 때문에 겹칠 일이 없다.
- 캡슐 뒤가 밝은 장면이어도 라벨 대비가 남는지 SE 캡처로 확인한다. 부족하면 `trackFill: .glassTintInk` 를 쓴다(컴포넌트 주석에 적힌 용도와 같다).
- 비율이 1:1 이라 뷰파인더가 가장 낮은 SE 에서도 캡슐(36pt + 패딩)이 뷰파인더 높이의 1/4 을 넘지 않는지 캡처로 확인한다.

### 3.6 동시성 경계

| 위치 | 격리 | 비고 |
|---|---|---|
| `CameraScreen` 탭·캡슐 | MainActor | `Task { await camera… }` 로 넘긴다. 이 Task 는 화면 생명주기에 묶이지 않지만 짧고 멱등이라 취소 처리를 두지 않는다 |
| `CameraEngine.zoom`·`zoomLevels` | MainActor | `await feed.setZoom` 뒤에 바꾼다. 연달아 탭하면 응답 순서대로 덮어쓰고, 마지막 값이 장치와 화면에서 같다(둘 다 `sessionQueue` 직렬 순서를 따른다) |
| `LiveCameraFeed.device` 와 모든 lock | `sessionQueue` | 기존 `isConfigured` 와 같은 규칙. 알림 클로저도 `sessionQueue.async` 로 넘긴다 |
| `MockCameraFeed.zoomFactor` | `Mutex` | 기존 `index`·`frames` 와 같은 방식 |
| `CameraEngine.devicePoint` | `nonisolated static` | 순수 함수이고 테스트에서 actor 없이 부른다 |

### 3.7 DEBUG 실행 인자

| 인자 | 동작 | 구현 |
|---|---|---|
| `-zoom 2` | 카메라가 시작되면 2× 를 적용한다 | `DebugLaunch.zoom: ZoomLevel?` 가 `UserDefaults` 에서 `"zoom"` 을 읽는다. `CameraScreen` 의 `.task(id: hasStarted)` 에서 `await camera.start()` 다음에 `if let z = DebugLaunch.zoom { await camera.setZoom(z) }` 를 부른다 |
| `-showFocus` | 뷰파인더 가운데에 초점 사각형을 고정해서 띄운다(사라지지 않음) | `DebugLaunch.showsFocus: Bool`. `onAppear` 에서 `focusMark` 를 뷰파인더 중앙으로 정하고, 사라지는 task 는 이 값이 켜져 있으면 건너뛴다 |

기존 인자와 같은 방식으로 `#if DEBUG` 가드 안에 둔다. `CLAUDE.md` 빌드 명령 절의 DEBUG 인자 목록에도 두 개를 더한다.

### 3.8 검증

**단위 테스트** (새 파일 `Tests/CameraZoomTests.swift`)

| 테스트 | 막는 것 |
|---|---|
| `ZoomLevel.available(maxFactor:)` 를 `1.0 → [.one]`, `1.99 → [.one]`, `2.0 → [.one, .two]`, `15 → [.one, .two]` 로 검사 | 2× 를 못 내는 기기에 캡슐이 뜨는 회귀 |
| `devicePoint`: 3:4 뷰 + 3:4 프레임에서 뷰 중앙 → `(0.5, 0.5)`, 뷰 왼쪽 위 → `(0, 1)` | 좌표 회전이 뒤집히는 회귀 |
| `devicePoint`: 300×300 뷰 + 3024×4032 프레임(1:1 비율 aspect-fill)에서 뷰 왼쪽 위 → `(0.125, 1)` | aspect-fill 크롭 보정 누락 |
| `devicePoint`: 뷰 밖 좌표를 넣으면 `0...1` 로 잘린다 | 범위 밖 POI 로 장치 예외 |
| `MockCameraFeed.zoomed`: extent 1000×800, factor 2 → extent `(0, 0, 500, 400)`. factor 1 → 크기가 그대로다 | Mock 줌이 중앙이 아니거나 원점이 어긋나는 회귀 |
| `@MainActor` — `CameraEngine(feed: MockCameraFeed())` 를 `start()` 한 뒤 `setZoom(.two)` → `zoom == .two`, `zoomLevels == [.one, .two]`, `frames.current` 의 폭이 장면 폭의 절반 | 엔진·Mock 연결 누락 |

Mock 을 쓰는 테스트는 `#if DEBUG` 로 감싼다(`make test` 는 Debug 로 돈다).

**시뮬레이터 캡처** (SE·Pro Max, 기본 글자 크기):

```bash
-hasStarted YES -coachStep done                 # 1× 캡슐
-hasStarted YES -coachStep done -zoom 2         # 2× 선택, 프리뷰가 확대됨
-hasStarted YES -coachStep done -showFocus      # 초점 사각형과 캡슐이 함께
-hasStarted YES -coachStep stamp                # 말풍선이 뜨면 캡슐이 숨는지
```

`-zoom 2` 로 셔터를 누르고, 결과 미리보기의 화각이 프리뷰와 같은지(Mock 크롭) 눈으로 확인한다.

**미검증(실기기 전용)**

| 번호 | 항목 | 방법 |
|---|---|---|
| E1 | 2× 에서 POI 가 크롭된 화면 기준인지 센서 전체 기준인지 | 2× 에서 화면 모서리의 가까운 물체를 탭한다. 초점이 그 물체에 맞으면 크롭 기준이고 지금 식을 그대로 쓴다. 다른 곳에 맞으면 3.3 의 보정 한 줄을 넣는다 |
| E2 | `devicePoint` 회전 방향 | 1× 에서 화면 위쪽 가까운 물체를 탭해 그 물체에 초점이 맞는지 본다 |
| E3 | 2× 촬영 결과가 프리뷰와 같은 화각인지 | 같은 장면을 프리뷰 캡처와 결과로 비교한다 |
| E4 | 48MP 기기에서 2× 화질(업샘플 여부) | 12MP 기기와 결과를 나란히 비교한다. 화질 차이가 크면 후속 과제로 넘긴다 |
| E5 | 피사체가 움직이면 연속 초점으로 돌아오는지 | 탭으로 고정한 뒤 카메라를 크게 움직인다 |

---

## 4. 자동 저장 기본 켜기 (G3)

### 4.1 결정

- 기본값 `false` 를 `true` 로 바꾼다. **두 선언 모두** 바꾼다(`ResultPreview.swift:20`, `SettingsSheet.swift:18`).
  완료 기준: `grep -rn "StorageKey.autoSave" TempFilm/Sources` 결과의 모든 줄이 `= true` 다.
- **권한은 첫 자동 저장 때 묻는다.** 첫 컷을 찍고 결과 미리보기가 뜨면 `.task` 의 자동 저장이 `requestAuthorization(for: .addOnly)` 를 부르고,
  이때 시스템 알림이 한 번 뜬다. 이미 있는 흐름이라 새 코드는 없다. 방금 찍은 컷이 화면에 있으니 "왜 묻는지" 맥락이 가장 분명한 순간이다.
  시작 카드에서 미리 묻지 않는다. 시작 카드는 카메라와 위치 두 권한을 이미 다루고 있어서, 세 번째 알림까지 이어지면 첫 실행 이탈이 늘어난다.
  사용 문구 `NSPhotoLibraryAddUsageDescription`("현상한 컷을 사진 앱에 저장하기 위해 필요해요.")는 그대로 둔다.
- **거부 시 자동 저장은 조용히 넘어간다.** 거부된 뒤에는 시스템이 다시 묻지 않으므로, 지금 코드대로면 컷마다 오류 알림이 뜬다(0절).
  자동 저장에서 `.denied` 가 나오면 알림 없이 끝내고, 결과 미리보기의 저장 타일은 "사진 앱에 저장"으로 남겨 둔다. 사용자가 그 타일을 직접 누르면
  지금처럼 알림("설정 앱에서 사진 추가를 허용해 주세요…")을 보여 준다. 권한 말고 다른 오류는 자동 저장이어도 알림을 띄운다.
  저장에 실패해도 컷은 현상소에 남아 있어 데이터가 사라지지 않는다.
- **이전 코드는 없다.** 0절 근거대로 배포한 적이 없는 앱이다. TestFlight 에 올린 적이 있다면 8절 Q2 를 본다.

### 4.2 변경

**`Views/Camera/ResultPreview.swift`**

```swift
@AppStorage(StorageKey.autoSave) private var autoSave = true

.task { if autoSave { await save(isAutomatic: true) } }

private func save(isAutomatic: Bool = false) async {
    …
    } catch PhotoLibrary.SaveError.denied {
        // 자동 저장은 컷마다 돌므로 거부 알림을 반복하지 않는다. 설정 footer 가 알려 준다.
        guard !isAutomatic else { return }
        saveError = "설정 앱에서 사진 추가를 허용해 주세요. 컷은 현상소에 남아 있어요."
    } catch { … }   // 그대로
}
```

수동 저장 버튼은 `save()` 를 그대로 부른다(기본값 `false`).

**`Services/PhotoLibrary.swift`** — 설정 footer 에서 쓸 값 하나를 추가한다.

```swift
/// 사용자가 추가 권한을 거부했거나 제한된 상태. 이때는 다시 묻지 않는다.
static var isDenied: Bool {
    switch PHPhotoLibrary.authorizationStatus(for: .addOnly) {
    case .denied, .restricted: true
    default: false
    }
}
```

View 가 Photos 를 직접 부르지 않는다는 규칙(핵심 규칙 3의 취지)을 지키려고 서비스에 둔다.

**`Views/Sheets/SettingsSheet.swift`** "저장" Section footer (`:81-83`):

| 상태 | footer |
|---|---|
| 자동 저장 켬, 권한 허용·아직 안 물음 | `찍은 컷을 현상이 끝나는 대로 사진 앱에 저장해요. 처음 저장할 때 사진 추가 권한을 물어봐요.` |
| 자동 저장 켬, 권한 거부 | `사진 추가 권한이 꺼져 있어 자동 저장이 되지 않고 있어요. 위의 "설정 앱에서 권한 열기"로 허용해 주세요.` |
| 자동 저장 끔 | `끄면 결과 화면에서 직접 저장할 때만 사진 앱에 넣어요.` |

- footer 는 `Text` 하나에 조건 분기만 둔다. 거부 문구는 `Color.amber` 로 강조하지 않고 기본 footer 색을 그대로 쓴다. 경고 색 토큰은 디자인 시스템에 없다.
- 권한 상태는 시트가 뜰 때 읽는다. 시트를 연 채 설정 앱에 갔다 와도 바로 갱신되지는 않는다. "권한" Section 의 `PhotoLibrary.permission` 도 지금 같은 방식이라 맞춰 둔다.

**시작 카드·안내 말풍선**: 바꾸지 않는다.
- `WelcomeCard` 문구(`WelcomeCard.swift:111-114`)는 저장을 언급하지 않는다.
- 말풍선 두 단계(각인 한 줄, 필름 교체)도 저장과 관계가 없다.
- 결과 미리보기의 "저장됨" 타일(`:196-200`)이 자동 저장 결과를 이미 보여 준다.

### 4.3 검증

**단위 테스트**: 새 논리는 `isAutomatic` 분기 하나다. 이 분기는 `PHPhotoLibrary` 실제 상태에 걸려 있어 단위 테스트로 재현할 수 없으므로, 테스트를 추가하지 않고 아래 수동 검증으로 대신한다.
`AppConfigurationTests` 의 `NSPhotoLibraryAddUsageDescription` 검사가 이미 있어서 권한 문구가 빠지는 회귀는 막혀 있다.

**시뮬레이터**

```bash
# 새로 설치(키 없음) → 첫 촬영 시 권한 알림이 뜨는지, 허용하면 타일이 "저장됨"이 되는지
xcrun simctl uninstall booted com.app.tempfilm
-hasStarted YES -coachStep done
# 거부 경로: 권한을 거부 상태로 만든 뒤 두 장 연속 촬영 → 알림이 뜨지 않는지, 수동 저장 시에만 뜨는지
xcrun simctl privacy booted revoke photos-add com.app.tempfilm
# 설정 footer 세 상태
-hasStarted YES -coachStep done -showSettings -scrollToBottom
-hasStarted YES -coachStep done -showSettings -scrollToBottom -autoSave NO
```

`simctl privacy` 의 `photos-add` 서비스 이름은 사용 중인 Xcode 의 `xcrun simctl help privacy` 로 확인하고 쓴다. 이름이 다르면 시뮬레이터 설정 앱에서 직접 끈다.
SE 에서 거부 footer(가장 긴 문구)가 잘리지 않는지 캡처한다.

**미검증(실기기)**: 실기기에서 첫 촬영 직후 권한 알림이 결과 미리보기의 인화 연출 위에 자연스럽게 뜨는지 본다.

---

## 5. 구현 순서 · 의존 관계

세 항목은 서로 독립이다. 겹치는 파일은 `SettingsSheet.swift`(G1 Section 추가와 G3 footer)와
`ResultPreview.swift`(G1 `info` 와 G3 `save`)다. 같은 파일을 두 에이전트가 동시에 쓰지 않도록 아래 순서로 진행한다.

| 순서 | 단위 | 건드리는 파일 | 완료 기준 |
|---|---|---|---|
| 1 | G3 자동 저장 | `ResultPreview.swift` · `SettingsSheet.swift` · `PhotoLibrary.swift` | 4.1 grep 기준, `make build` 경고 0, 4.3 거부 경로에서 알림이 반복되지 않음 |
| 2 | G1 동네 토글 | `FilmOptions.swift` · `CutInfo.swift` · `CameraScreen.swift` · `ResultPreview.swift` · `CutDetailScreen.swift` · `DarkroomScreen.swift` · `SettingsSheet.swift` · `StampTests.swift` · `FilmRendererTests.swift` | `make test` 통과, 2.6 캡처에서 동네가 남은 화면이 없음 |
| 3 | G2 줌·초점 | `CameraEngine.swift` · `LiveCameraFeed.swift` · `MockCameraFeed.swift` · `CameraScreen.swift` · `FocusSquare.swift`(새 파일) · `GlassSegmentedPicker.swift`(접근성 매개변수, 필요할 때만) · `DebugLaunch.swift` · `CameraZoomTests.swift`(새 파일) | `make test` 통과, 3.8 시뮬레이터 캡처, E1–E5 는 실기기에서 별도로 확인 |
| 4 | 문서 | `CLAUDE.md`(DEBUG 인자 `-zoom`·`-showFocus`, `-stampsNeighborhood NO` 사용 예) · `docs/claude/architecture.md`(카메라 화면 배치: 뷰파인더에 줌 캡슐과 초점 사각형이 생김, `CameraFeed` 메서드, 설정 항목) | 코드와 문서가 어긋나지 않음 |

- 1과 2는 작고 위험이 낮아 한 사람이 이어서 해도 된다. 3이 가장 크므로 따로 맡긴다.
- 2와 3은 둘 다 `CameraScreen.swift` 를 건드린다. 2의 변경은 `:62` 한 줄이라, 3을 2보다 먼저 하면 3 담당이 이 한 줄도 같이 고친다.
- 새 파일은 `Project.swift:48` `buildableFolders: ["Sources", "Resources"]` 가 자동으로 잡는다. 테스트 폴더도 같은 방식인지 `Project.swift` 에서 확인한다.
- 명령: `cd TempFilm && make build` → `cd TempFilm && make test`. 기대 결과는 빌드 성공, deprecated 경고 0, 기존 테스트와 새 테스트 모두 통과다.

---

## 6. 바뀌는 파일 요약

| 파일 | G1 | G2 | G3 |
|---|---|---|---|
| `Models/FilmOptions.swift` | `StorageKey.stampsNeighborhood` | | |
| `Models/CutInfo.swift` | `showingNeighborhood(_:)` | | |
| `Services/CameraEngine.swift` | | `ZoomLevel`, `CameraFeed` 3메서드, 엔진 `zoom`·`zoomLevels`·`setZoom`·`focus`·`devicePoint` | |
| `Services/LiveCameraFeed.swift` | | `device` 저장, 줌·초점·영역 변화 알림 | |
| `Services/MockCameraFeed.swift` | | `zoomFactor`, `zoomed(_:factor:)` | |
| `Services/PhotoLibrary.swift` | | | `isDenied` |
| `Views/Camera/CameraScreen.swift` | 각인 줄 `info` | 탭 초점, `bottomOverlay`, 줌 캡슐, DEBUG 적용 | |
| `Views/Camera/FocusSquare.swift` (새) | | 초점 사각형 | |
| `Views/Camera/ResultPreview.swift` | `info` 계산 프로퍼티 | | 기본값 `true`, `save(isAutomatic:)` |
| `Views/Darkroom/CutDetailScreen.swift` | 제목·`info` | | |
| `Views/Darkroom/DarkroomScreen.swift` | 셀·롤 제목 | | |
| `Views/Sheets/SettingsSheet.swift` | "각인" Section | | 기본값 `true`, footer 분기 |
| `Views/Common/GlassSegmentedPicker.swift` | | 접근성 라벨 매개변수(필요할 때만) | |
| `App/DebugLaunch.swift` | | `zoom`, `showsFocus` | |
| `Tests/StampTests.swift` · `Tests/FilmRendererTests.swift` | 2.6 | | |
| `Tests/CameraZoomTests.swift` (새) | | 3.8 | |

---

## 7. 위험

| 위험 | 정도 | 대응 |
|---|---|---|
| `CameraFeed` 에 메서드를 추가하면 Live·Mock 두 구현이 모두 컴파일 에러가 난다 | 낮음 | 구현은 둘뿐이고, 테스트용 가짜 feed 는 없다(0절). 한 단위(5절 순서 3) 안에서 둘을 같이 고친다. 기본 구현으로 에러를 숨기지 않는다 |
| `DebugLaunch.seed` 가 `MockCameraFeed().scenes` 를 쓴다 | 낮음 | `scenes` 는 원본 장면 그대로 두고, 줌은 내보낼 때만 적용한다. 그러면 시드 사진에는 영향이 없다 |
| 탭 좌표 회전·줌 기준이 실기기에서 틀릴 수 있다 | 중간 | 순수 함수 하나에 모아 두고 테스트로 고정한다. E1·E2 결과에 따라 한 곳만 고친다 |
| 동네 토글 기본값 `true` 를 화면마다 따로 선언한다 | 중간 | 선언이 5곳이다. 완료 기준에 `grep -rn "StorageKey.stampsNeighborhood"` 결과가 모두 `= true` 인지 넣는다 |
| 동네를 끄고 저장한 사진을 사용자가 "앱이 동네를 지웠다"고 오해한다 | 낮음 | 저장 값은 그대로라 다시 켜면 돌아온다고 footer 에 적는다 |
| 자동 저장 거부가 조용하면 저장된 줄 알 수 있다 | 중간 | 저장 타일이 "저장됨"으로 바뀌지 않고, 설정 footer 가 거부 상태를 알려 준다. 첫 거부는 사용자가 알림에서 방금 고른 결과다 |
| 줌 캡슐이 밝은 장면에서 대비가 약하다 | 낮음 | 3.5 의 `trackFill` 대안 |
| 열 때문에 `maxAvailableVideoZoomFactor` 가 실행 중에 2 아래로 떨어진다 | 낮음 | `setZoom` 의 반환값으로 화면 상태를 맞춘다(3.3). 2× 상태에서 줄어든 순간은 다음 줌 조작 전까지 화면에 2× 가 남는다. 일어날 일이 드물어 KVO 관찰은 두지 않는다 |

---

## 8. 열린 질문

사용자가 정해야 하는 것만 적는다.

| 번호 | 질문 | 내 추천 | 달라지면 바뀌는 범위 |
|---|---|---|---|
| Q1 | 동네 각인을 껐을 때 **이미 찍은 컷**에도 적용할까? | 적용한다(2.1). 원본에 각인이 구워져 있지 않아 컷마다 다르게 두려면 Shot 에 컷별 값을 따로 저장해야 한다 | 컷별로 하려면 `Shot` 에 `hidesNeighborhood: Bool` 필드를 추가하고(SwiftData 경량 이전), 찍는 순간의 토글 값을 저장한다. 표시 지점 4곳은 토글 대신 그 필드를 본다 |
| Q2 | TestFlight 로 이미 나간 빌드가 있나? | 없다고 보고 이전 코드를 두지 않는다 | 있다면 테스터 기기 중 설정에서 자동 저장을 한 번이라도 건드린 기기만 예전 값이 남는다. 이전이 필요하면 `hasStarted` 처럼 일회성 플래그로 한 번만 `autoSave = true` 를 쓰는 코드를 `TempFilmApp` 에 둔다 |

- **결정 Q1**: 동네 각인을 끄면 이미 찍은 컷에도 적용한다(표시·내보내기 시점 적용, `Shot` 필드 추가·SwiftData 이전 없음). — 2026-12-10
- **결정 Q2**: TestFlight 로 나간 빌드는 없다고 본다. 자동 저장 기본값 변경에 이전 코드·마이그레이션 플래그를 두지 않는다. — 2026-12-10

---

## 부록 A. 확인한 SDK 근거

iPhoneOS 27.2 SDK `AVFoundation.framework/Headers/AVCaptureDevice.h` 에서 확인했다. 아래 API 중 deprecated 로 표시된 것은 없다.

| API | 쓰는 곳 | 메모 |
|---|---|---|
| `videoZoomFactor` | Live `setZoom` | 모든 출력에 중앙 크롭을 적용한다. `lockForConfiguration` 이 필요하다 |
| `minAvailableVideoZoomFactor` · `maxAvailableVideoZoomFactor` | Live `setZoom`·`maxZoomFactor` | 시스템 압력이나 깊이 전달에 따라 바뀔 수 있다 |
| `focusPointOfInterest` · `isFocusPointOfInterestSupported` · `focusMode` · `isFocusModeSupported(_:)` | Live `focus` | `.autoFocus` / `.continuousAutoFocus` |
| `exposurePointOfInterest` · `isExposurePointOfInterestSupported` · `exposureMode` · `isExposureModeSupported(_:)` | Live `focus` | `.autoExpose` / `.continuousAutoExposure` |
| `isSubjectAreaChangeMonitoringEnabled` · `subjectAreaDidChangeNotification` | Live 초점 복귀 | AVCam 패턴 |
| `secondaryNativeResolutionZoomFactors` | 쓰지 않는다(E4 참고용) | iOS 16+, `NS_REFINED_FOR_SWIFT` |
| `dualCameraSwitchOverVideoZoomFactor` | **쓰지 않는다** | deprecated |

POI 좌표계 정의는 `AVCaptureVideoPreviewLayer.h:148` 을 따른다. "{0,0} 은 회전하지 않은 사진의 왼쪽 위, {1,1} 은 오른쪽 아래"다.
`AVCaptureVideoPreviewLayer` 는 쓰지 않으므로(프리뷰는 Metal) 변환은 `devicePoint` 가 직접 한다.

## 부록 B. 문서와 코드의 차이

| 문서 | 내용 | 코드 |
|---|---|---|
| `docs/claude/architecture.md` 서비스 표 | 카메라 추상화를 `CameraEngine` 으로만 적었다 | 장치 경계는 `CameraFeed` 프로토콜이고, `CameraEngine` 은 그 위의 `@Observable` 상태다. 5절 순서 4에서 문서를 고친다 |
| `docs/claude/architecture.md` 카메라 화면 배치 | 뷰파인더에 컨트롤 없음(말풍선만) | 이번 변경 뒤에는 줌 캡슐과 초점 사각형이 생긴다. 5절 순서 4에서 고친다 |
