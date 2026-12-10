# 온도필름 (TempFilm) 설계 명세 — 2026-12-07

## 1. 의도
촬영 순간의 동네·기온·날씨·날짜가 필름 프레임 하단에 자동 각인되는 원탭 빈티지 필름 카메라.
편집 없이 켜서 찍으면 인스타 피드/스토리용 컷이 완성된다.

비목표: 보정 슬라이더, 계정·서버·클라우드 동기화, 동영상, 전면 카메라 외 렌즈 전환 UI, 결제.
실패로 보는 것: 유리 UI가 사진을 가림, 글자 잘림, 시뮬레이터에서 아무것도 확인할 수 없음.

## 2. 고정 조건
- iOS 26.0+, iPhone, 세로 전용, SwiftUI, Swift 6. 서드파티 의존성 0.
- 번들 ID `com.app.tempfilm`. 표시 이름 `온도필름`. UI 문구는 한국어.
- 화면은 다크 고정(`preferredColorScheme(.dark)`).
- 모든 글자가 SE(375×667)와 큰 기기에서 잘리지 않는다. `…`·바 아래 가림·한 글자 줄바꿈 금지.
- `@Observable` MV 패턴. ViewModel 없음. View ↔ `CameraEngine` / `LocationWeatherService` / `FilmRenderer` 분리.

## 3. 화면
### 3.1 루트
`TabView` 3탭: `카메라`(camera.aperture) / `현상소`(photo.stack) / `필름 랩`(film.stack).
`tabViewBottomAccessory`: 평소 `🎞️ Warm Daylight · 창천동 12°C 맑음 · 12컷`(12컷 = 오늘 찍은 수),
현상 중에는 `현상 중…` + 작은 진행 표시. 탭하면 필름 교체 시트. 좁으면 `ViewThatFits`로 두 줄.
시스템 플로팅 탭바·액세서리를 그대로 쓰고 직접 그리지 않는다.

### 3.2 카메라
- 상단 `toolbar`: leading 위치·날씨 배지, trailing 설정. `ToolbarItem` + `ToolbarSpacer`.
- 뷰파인더: 3:4 / 4:5, 남는 공간에 aspect-fit(작은 기기는 줄어든다). 필름 효과 실시간.
- 뷰파인더 위 유리 컨트롤(`GlassEffectContainer` + `.glassEffect(.regular.interactive(), in:)`):
  좌상 플래시, 우상 비율, 하단 가장자리 필름 다이얼(프리셋 필). 피사체 중앙은 비운다.
- 뷰파인더 하단에 각인 미리보기 한 줄: 기온 SF Mono 15 Semibold + 세부(동네 · 날씨 · 날짜) SF Mono 12, amber.
  좁으면 `ViewThatFits`로 기온 + 세부 두 줄. 날씨가 없으면 기온 자리에 무드 라벨.
- 날씨 필름 제안(1단계): 실제 날씨가 있고 `mood.suggestedPreset`이 현재 필름과 다를 때만 뷰파인더 안 다이얼 위 8pt에
  유리 캡슐 칩(`비 오는 날엔 Rainy Cool` + `장착` + 닫기). 한 번 탭으로 장착, 닫으면 그 무드는 앱을 다시 실행할 때까지 숨김.
  무드 태그만 있을 때(위치 거부·날씨 실패)와 카메라를 못 쓸 때(권한 거부·실패)는 칩을 띄우지 않는다.
  사진 중앙·다이얼·셔터·각인 미리보기를 가리거나 밀지 않는다. SE는 문구 두 줄.
- 아래 줄: 최근 컷 썸네일(좌) · 셔터(중앙) · 프레임 스타일(우).
- 필름 다이얼: 가로 스크롤 `.viewAligned` + `.scrollPosition`, 선택 유리 캡슐이 `@Namespace`+`glassEffectID`로 모핑,
  `.sensoryFeedback(.selection, trigger:)`, `scrollTransition` 스케일·오퍼시티.
- 셔터: 눌림 스프링 ButtonStyle → 순간 암전 블링크 → `.sensoryFeedback(.impact(weight: .heavy), trigger:)`.

### 3.3 현상 완료 프리뷰
촬영 직후 프레임이 입혀진 컷이 아래에서 슬라이드 인하며 살짝 틸트. 드래그하면 틸트가 따라온다.
버튼(1단계): 주 동작 `스토리용 9:16으로 공유`(amber 틴트 유리 캡슐, 시스템 공유 시트, 스토리 규격),
보조 유리 캡슐 3개 `사진 앱에 저장` · `원본 공유` · `계속 찍기`. 컷 크기는 남은 공간에 맞춘다(작은 기기에서 줄어든다).
Reduce Motion이면 페이드만.

### 3.4 현상소
- 배경 `MeshGradient`(날씨 무드에 반응, 천천히 흐름).
- 날짜별 "필름 롤" 섹션(헤더: 날짜 · 동네 · 컷 수). 컷은 폴라로이드/35mm 모양 그대로.
- 툴바: `PhotosPicker`로 앨범 사진 가져와 현상(날짜+무드 태그만 각인, 현재 날씨를 옛 사진에 붙이지 않는다).
- 빈 상태: `아직 현상한 컷이 없어요` + 카메라로 가기.
- 상세: 큰 컷, 프레임 3종 전환(모핑 선택기), 한 줄 메모, `스토리 9:16` / `피드 4:5` 원탭 공유(시스템 공유 시트), 저장, 삭제(확인 후).

### 3.5 필름 랩
- 같은 `MeshGradient` 배경 + Liquid Glass 카드.
- 4개 프리셋 카드(샘플 장면에 실제 필터를 적용한 미리보기, 한 줄 설명, 장착 버튼).
- 프레임 스타일·비율 기본값, 무드 태그 선택.

### 3.6 시트
- 필름 교체 시트(액세서리 탭): 현재 날씨 요약 + 프리셋 4개 + 최근 컷.
  날씨 요약 카드 안 제안 행(`맑은 날엔 Warm Daylight` + `장착`/`장착됨`)을 탭하면 바로 장착한다.
  제안 행은 실제 날씨가 있을 때만 보인다(무드 태그만으로는 추천하지 않는다).
- 설정: 위치/날씨 상태와 새로고침, 권한 설정 열기, 자동 저장 토글, 날씨 데이터 출처
  (WeatherKit 사용 시 Apple Weather 마크·법적 링크, Open-Meteo 출처 표기), 개인정보 처리방침 링크.

### 3.7 권한·실패
- 카메라 거부: 안내 + 설정 열기. 현상소·필름 랩은 계속 동작.
- 위치 거부/날씨 실패: 날짜 + 사용자가 고른 무드 태그(`맑은 날`, `비 오는 날`, `노을`, `밤 산책`, `흐림`, `눈`)를 각인.
- 저장 실패(디스크·사진 권한): 알림으로 알리고 컷을 버리지 않는다.

## 4. 시각 토큰
| 토큰 | 값 |
|---|---|
| ink(필름 블랙) | #0E0C0B |
| paper(폴라로이드 화이트) | #F6F1E7 |
| paperInk | #2B2723 |
| amber(강조·35mm 각인) | #FF9A3C |
| 간격 | 4 / 8 / 12 / 16 / 24 |
| radius | 컷 4, 카드 24, 캡슐 |
| 글꼴 | UI SF Pro(Dynamic Type 스타일), 각인 SF Mono |

MeshGradient 무드(3×3): clear 하늘색·살구, rain 청회색·남색, sunset 주황·자주, night 남색·보라, cloudy 회청, snow 옅은 청백.
`TimelineView`로 낮은 프레임 갱신, Reduce Motion이면 정지.

## 5. 필름 파이프라인
| 프리셋 | 성격 |
|---|---|
| Warm Daylight | 따뜻한 색온도, 살짝 올린 채도, 부드러운 하이라이트 |
| Rainy Cool | 차가운 색온도, 낮은 채도, 들린 블랙 |
| Night Cine 800 | 텅스텐 청록 그림자 + 붉은 하이라이트 번짐(블룸), 강한 그레인 |
| Mono Tri-X | 흑백, 높은 콘트라스트, 굵은 그레인 |

공통: 미세 그레인(`CIRandomGenerator`) + 비네팅. 실시간 프리뷰와 저장본이 **같은 필터 함수**를 쓴다.
실시간: `AVCaptureVideoDataOutput` → CIImage → Metal 뷰. 촬영: `AVCapturePhotoOutput`.

프레임(`FilmRenderer`, CoreGraphics 한 경로 — 화면·저장·공유 공용):
- polaroid: paper 여백, 하단 두꺼운 각인 영역
- film35: 검은 띠 + 퍼포레이션 + amber 각인
- none: 사진 우하단에 작은 각인
각인(1단계, 기온 중심): 큰 기온(`12°C`) + 작은 세부 두 줄(`창천동` / `맑음 · 2026.12.07`).
단위 u = 사진 폭/100. 기온 monospaced semibold T·u(polaroid 12 · film35 11 · none 10), 세부 monospaced 4u.
날씨가 없으면 기온 자리에 무드 라벨, 세부는 날짜 한 줄. 긴 동네 이름은 단어 단위 줄바꿈 후 세부만 최소 3u까지 축소,
기온은 줄이지 않는다. 메모는 폴라로이드 각인 위에 줄 제한 없이. 폴라로이드 하단 띠는 날씨가 없어도 최소 24u.
상세 값: `design/HANDOFF.md` §9.1, 시안과 달라진 점: §9.5.
공유 규격: 스토리 1080×1920, 피드 1080×1350. 컷 전체가 잘리지 않게 배치.

## 6. 데이터·서비스
- SwiftData `Shot`: id, createdAt, fileName(필터 적용·프레임 없는 JPEG), preset, frame, memo, neighborhood?, temperatureC?, condition?, moodTag?.
  프레임은 표시·내보내기 때 입힌다(나중에 바꿀 수 있게).
- `LocationWeatherService`: CoreLocation(when-in-use) → 동네명(역지오코딩, 동 단위) → WeatherKit, 실패 시 Open-Meteo
  (`current=temperature_2m,weather_code,is_day`, 좌표는 소수 2자리로 반올림해 전송).
- Mock: 시뮬레이터는 카메라를 자동으로 Mock으로(절차적으로 그린 색감 풍부한 장면에 같은 필터 적용), 날씨는 Mock 값(창천동 12°C 맑음).
  Mock은 별도 파일. Preview에서도 같은 Mock 사용.
- DEBUG 실행 인자: `-tab camera|darkroom|lab`, `-seedSampleShots`, `-denyWeather`, `-showResult`, `-showDetail`.
- `PrivacyInfo.xcprivacy` 포함(UserDefaults 사용 사유).

## 7. 검증
- 단위 테스트: 각인 문자열(정상/폴백), weather code 매핑, Open-Meteo 디코딩, 비율 크롭 계산, 내보내기 크기.
- 시뮬레이터: iPhone SE(3세대, 있으면)와 큰 기기에서 모든 화면 캡처. 잘림·가림 확인.
- 실기기 카메라·WeatherKit(유료 팀 필요)·햅틱은 시뮬레이터에서 검증 불가 — 미검증으로 보고한다.

## 8. 접근 방식
- A(채택): 단일 앱 타깃, Apple 프레임워크만, 각인 합성은 CoreGraphics 하나. 화면과 저장본이 항상 일치.
- B: SwiftUI `ImageRenderer`로 합성 — 코드는 짧지만 MainActor에서 원본 해상도 렌더, 화면 크기 의존.
- C: 모듈 분리(Tuist 멀티 모듈) — 앱 규모에 비해 과함.
