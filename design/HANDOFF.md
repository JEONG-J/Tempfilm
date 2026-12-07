# 온도필름 디자인 핸드오프

- 시안 파일: `design/TempFilm.pen` (Pen). 한 페이지에 왼쪽부터 오른쪽으로 배치했다.
- 내보낸 PNG: `design/exports/` (2x)
- 장면 이미지: `design/images/{street,riverside,rain,night,park}_{warm,rainy,night,mono}.jpg`. CoreImage 파이프라인을 흉내 내 렌더링했다.
- 기준 명세: `docs/superpowers/specs/2026-12-07-tempfilm-design.md`
- 작성일: 2026-12-07

## 1. 화면 목록

| # | 화면 | 노드 id | 크기 | PNG |
|---|---|---|---|---|
| 00 | 토큰 · 컴포넌트 보드 | mDlTL | 1240×1918 | exports/00-tokens-components.png |
| 01 | 카메라 | VdxQJ | 402×874 | exports/01-camera.png |
| 02 | 현상 완료 프리뷰 | FFfQ5 | 402×874 | exports/02-result-preview.png |
| 03 | 현상소 | hZhdL | 402×874 | exports/03-darkroom.png |
| 04 | 컷 상세 | QJEe0 | 402×874 | exports/04-cut-detail.png |
| 05 | 필름 랩 | EQN6d | 402×874 | exports/05-film-lab.png |
| 06 | 필름 교체 시트 | qhDWX | 402×874 | exports/06-film-swap-sheet.png |
| 07 | 설정 | cztZI | 402×874 | exports/07-settings.png |
| 08 | 카메라 – 위치 거부(무드 태그) | S1by8 | 402×874 | exports/08-camera-location-denied.png |
| 09 | 현상소 빈 상태 | AYIHX | 402×874 | exports/09-darkroom-empty.png |
| 10 | 카메라 – iPhone SE | Wpab6 | 375×667 | exports/10-camera-iphone-se.png |
| 11 | 프리셋 · 프레임 · 액세서리 상태 보드 | p2YlN3 | 1060×1281 | exports/11-presets-frames-board.png |

### 컴포넌트

| 이름 | id |
|---|---|
| Status Bar | dtTWm |
| Glass Capsule | yEg67 |
| Glass Circle | xAQR3 |
| Shutter Button | bRjcY |
| Film Dial | B7B2r |
| Tab Bar + Accessory | xlKLq |
| Cut (변형 `frame`: polaroid / film35 / none) | JsS77 |

## 2. 토큰

| 토큰 | 값 | 용도 |
|---|---|---|
| ink | #0E0C0B | 카메라 배경, 스크림 |
| paper | #F6F1E7 | 폴라로이드 프레임, 기본 글자색 |
| paperInk | #2B2723 | 폴라로이드 위 스탬프 |
| amber | #FF9A3C | 강조, 선택 상태, 주 버튼 |
| text-primary | #F6F1E7 | |
| text-secondary | #F6F1E7 · 70% (B3) | |
| text-tertiary | #F6F1E7 · 50% (80) | |
| glass-fill | #FFFFFF · 12% (1F) | |
| glass-fill-strong | #FFFFFF · 20% (33) | 선택된 세그먼트, 다이얼 칩 |
| glass-tint-amber | #FF9A3C · 35% (59) | |
| surface-sheet | #1B1816 | 설정 시트 |
| surface-cell | #FFFFFF · 7% (12) | 그룹 셀, 시트 안 타일 |
| hairline | #FFFFFF · 12% (1F) | 구분선 |

- 간격: 4 / 8 / 12 / 16 / 24
- 모서리: 컷 4, 카드 24, 캡슐 999 (`Capsule()`)
- 추가로 쓴 반경:
  - 그룹 셀 20
  - 시트 38 (iOS 26 시트 기본)
  - 필름 랩 프리셋 행 20
  - 시트 프리셋 타일 18, 타일 사진 12
  - 메모 필드 16

### 타이포그래피 (시안 폰트 → 앱 폰트)

| 역할 | 크기/굵기 | SwiftUI |
|---|---|---|
| 큰 제목 (현상소, 필름 랩) | 34 / Bold | `.largeTitle.bold()` (네비게이션 large title) |
| 결과·빈 상태 제목 | 22 / Bold | `.title2.bold()` |
| 시트 제목 | 20 / Bold | `.title3.bold()` |
| 화면 헤더, 주 버튼 | 17 / Semibold | `.headline` |
| 셀 라벨 | 16 / Regular | `.body` 근사 (17) |
| 롤 헤더 | 17 / Semibold | `.headline` |
| 보조 설명 | 13 / Regular | `.footnote` |
| 그룹 머리말, 캡션 | 12–13 | `.caption` / `.footnote` |
| 탭 라벨 | 10 / Semibold | 시스템 TabView 기본 |
| 스탬프 미리보기 (카메라) | SF Mono 12 / Medium, amber | `.system(size:12, design:.monospaced)` |
| 폴라로이드 스탬프 | SF Mono 11 / Medium, paperInk | |
| 35mm 가장자리 스탬프 | SF Mono 10, amber | |
| 프레임 없음 스탬프 | SF Mono 9, paper, 그림자 | |

모든 텍스트는 `lineLimit` 없이 줄바꿈을 허용한다. 좁은 폭에서는 직접 줄을 나눈다(예: 날짜·동네 / 기온·날씨).

## 3. Liquid Glass 근사값 (시안 전용)

시안에서 쓴 값:

- 채움 #FFFFFF1F
- 배경 블러 20
- 그림자 y6, blur 20, #0000004D
- 안쪽 1px 그라데이션 테두리: 225°, #FFFFFF8C → #FFFFFF14 → #FFFFFF40

앱에서는 `.glassEffect()` / `.glassEffect(.regular.interactive())` 와 `GlassEffectContainer` 로 바꾼다. 위 값은 재현하지 않는다.

## 4. 화면별 레이아웃 값 (pt)

### 01 카메라 (402×874)

| 요소 | 값 |
|---|---|
| 상태 바 | 0–62 |
| 툴바 | y62, 높이 44, 좌우 16. leading 날씨 배지 캡슐, trailing 설정 원형 44 |
| 날씨 배지 | 캡슐, padding 10/14, gap 6, 아이콘 16, 라벨 14 Semibold "창천동 · 12°C 맑음" |
| 뷰파인더 | x18 y116, 366×488 (3:4), radius 24. 남은 공간에 aspect-fit |
| 뷰파인더 위쪽 컨트롤 | inset 12. 플래시 원형 40 (좌상), 비율 캡슐 "3:4" SF Mono (우상). 가운데는 비워 둔다 |
| 필름 다이얼 | 뷰파인더 아래 가장자리, 높이 48 영역, 가운데 정렬, gap 8 |
| 다이얼 선택 칩 | padding 7/14/7/7, 스와치 24, 이름 13 Semibold, 채움 glass-fill-strong + amber 15%, amber 테두리 |
| 다이얼 비선택 항목 | 38 원, 스와치 20. 이름은 표시하지 않는다 |
| 스탬프 미리보기 | y614. amber 점 6 + SF Mono 12 Medium amber, 가운데 정렬 |
| 촬영 행 | y640, 높이 80, 좌우 18, 안쪽 padding 0/24, space-between |
| 최근 컷 썸네일 슬롯 | 64. 42×52 폴라로이드, 6° 회전 |
| 셔터 | 76 (paper 4px 안쪽 링 + 60 원판, 방사형 #FFFFFF → #ECE4D4) |
| 프레임 스타일 버튼 | 글래스 원형 52 + 폴라로이드 글리프 20×24 |
| 하단 액세서리 + 탭 바 | x20 y734, 폭 362. 액세서리 50 + gap 8 + 탭 바 62. 하단 여백 20 |

### 하단 액세서리 (`tabViewBottomAccessory`)

- padding 12/16, gap 10
- 아이콘: 26 원, amber 18% 채움, film 아이콘 amber
- 1줄: "Warm Daylight · 창천동 12°C 맑음 · 12컷", 13 Semibold
- 오른쪽 끝: chevron-up
- 현상 중 상태: 1줄 "현상 중…", 56×4 진행 바(amber), chevron 숨김. 보드 11 참고
- 좁은 폭(SE): `ViewThatFits` 로 두 줄 전환
  - 1줄 "Warm Daylight · 12컷" (13 Semibold)
  - 2줄 "창천동 12°C 맑음" (12, secondary)

### 탭 바

- iOS 26 시스템 `TabView` 를 그대로 쓴다.
- 시안 값: 높이 62, padding 4. 선택 탭은 #FFFFFF1F 채움에 아이콘과 라벨이 amber.
- 앱에서는 `.tint(amber)` 만 지정한다.

### 02 현상 완료 프리뷰

| 요소 | 값 |
|---|---|
| 스크림 | 카메라 위 전체, #0E0C0B · 70% + 블러 28 |
| 헤더 | y66. "현상 완료" 17 Bold, "Warm Daylight · 폴라로이드" 13 secondary |
| 컷 | 폴라로이드 폭 296, 사진 높이 340, 3° 회전. 영역 y124–684 가운데 |
| 버튼 영역 | x20 y700, 폭 362, gap 12 |
| 주 버튼 | "사진 앱에 저장": amber 채움, 캡슐, 높이 52, ink 17 Semibold, download 아이콘 |
| 보조 버튼 | "공유", "계속 찍기": 글래스 캡슐 2개, 각 fill, 높이 52 |
| 모션 | 아래에서 슬라이드인하며 기울어짐. Reduce Motion 이면 페이드 |

### 03 현상소

| 요소 | 값 |
|---|---|
| 배경 | 날씨 메시 (맑음) + 위쪽 ink 스크림 |
| 툴바 | trailing 글래스 원형 44, image-plus 아이콘 (PhotosPicker) |
| 큰 제목 | y104 |
| 롤 헤더 | 좌우 20. "12월 7일 · 창천동" 17 Semibold + 개수 캡슐 ("2컷", SF Mono 12 Semibold, padding 4/10, 글래스) |
| 오늘 롤 | 폴라로이드 2장, 폭 156, 사진 176, 회전 +2.5° / −2°, gap 20 |
| 이전 롤 | 글래스 네거 슬리브 카드: radius 24, padding 12, gap 10. 35mm 컷 3장, 폭 106, 사진 104 |
| 슬리브 위치 | 하단 y ≤ 726 (액세서리 734 위) |

### 04 컷 상세

| 요소 | 값 |
|---|---|
| 배경 | 메시 (노을) |
| 툴바 | 뒤로(chevron-left) · 가운데 제목 "12월 7일 · 창천동" 15 Semibold · 삭제(trash) 글래스 원형 44 |
| 삭제 | `confirmationDialog` 로 확인 |
| 컷 | 폴라로이드 폭 272, 사진 300, −1.5°. 메모 줄 표시 (13, paperInk 70%) |
| 프레임 스위처 | x20 y544, 362×44, 글래스 캡슐, padding 4, 세그먼트 3개 (폴라로이드 / 35mm / 없음). 선택 세그먼트 glass-fill-strong, 14 Semibold |
| 메모 필드 | y600, padding 13/16, radius 16, 글래스, pencil-line 16 + 15 Regular |
| 공유 행 | y664, gap 12. "스토리 9:16" / "피드 4:5" 글래스 캡슐 52 |
| 저장 버튼 | y728, amber 캡슐 52 |
| 탭 바 | 숨김. push 화면이라 `.toolbar(.hidden, for: .tabBar)` |

### 05 필름 랩

| 요소 | 값 |
|---|---|
| 배경 | 메시 (맑음) |
| 큰 제목 | y104 |
| 프리셋 행 | y166, gap 6. 글래스 행: radius 20, padding 6/12/6/6, gap 12 |
| 행 구성 | 샘플 40×50 r4 · 이름 16 Semibold + 설명 13 secondary · 오른쪽 버튼 |
| 장착 버튼 | 캡슐 padding 7/12, glass-fill-strong, "장착" 13 Semibold |
| 장착됨 | amber 채움 + ink 체크 아이콘·라벨, 행 테두리 amber 60% |
| 기본값 카드 | y446, padding 14, gap 10, radius 24, 하단 y720 |
| 기본값 카드 내용 | 프레임 세그먼트 (라벨 52 폭 + 34 높이 캡슐), 비율 3:4 / 4:5, 무드 태그 머리말 + 캡션 12 tertiary, 칩 3×2 (높이 32, 아이콘 14 + 13, 선택 칩은 amber 틴트 + amber 테두리) |

### 06 필름 교체 시트

| 요소 | 값 |
|---|---|
| 배경 | 카메라 + 검정 36% 디밍 |
| 시트 | x8, 폭 386, 하단 inset 8 (y259–866), radius 38 |
| 시트 채움 | #1B1816 · 88% + 블러 30 + 글래스 테두리 |
| 시트 여백 | padding 8/20/24/20, gap 16 |
| 그래버 | 36×5 |
| 헤더 | "필름 교체" 20 Bold + 닫기 글래스 원형 36 |
| 날씨 요약 | surface-cell r20, padding 14. 40 원 아이콘 + "창천동 · 12°C · 맑음" 16 Semibold / "오후 3:20 갱신 · 맑은 날엔 Warm Daylight" 13 |
| 프리셋 | 2×2 타일, gap 12. 타일 padding 8, r18, 사진 높이 92 r12, 이름 14 Semibold |
| 선택 타일 | amber 1.5 테두리 + amber 12% 채움 + 우상단 24 원 체크 |
| 최근 컷 | 헤더 + 썸네일 4개 (높이 72, r8, gap 8) |
| detent | `.presentationDetents([.medium, .large])` 권장 |

### 07 설정

| 요소 | 값 |
|---|---|
| 시트 | large detent, y56, radius 38, surface-sheet |
| 헤더 | 가운데 "설정" 17 Semibold, trailing "완료" 글래스 캡슐 36 (amber 15 Semibold) |
| 그룹 | 머리말 13 secondary, 셀 박스 r20 surface-cell, 셀 padding 11/16, 아이콘 18 + 16 Regular + 값 15 secondary. 셀 사이 hairline |
| 그룹 순서 | 위치·날씨 (새로고침) → 권한 (상태 점 #5BD17A, "설정 앱에서 권한 열기") → 저장 (토글 51×31 amber) → 날씨 데이터 출처 (Apple 날씨 · 법적 고지 링크 / Open-Meteo · CC BY 4.0) → 버전 |
| 앱 구현 | `Form` + `.formStyle(.grouped)` 로 바꿔도 된다 |

### 08 카메라 – 위치 거부

| 요소 | 값 |
|---|---|
| 배지 | map-pin-off + "위치 꺼짐 · 노을" |
| 메뉴 | 배지 아래 `Menu` (x16 y112, 폭 260, r24, 글래스 다크 #2A2522D9 + 블러 30) |
| 메뉴 내용 | 머리말 2줄 → 무드 6개 (행 42, 체크 슬롯 16 + 16 라벨 + 18 아이콘, 선택 행 #FFFFFF14) → 구분선 → "위치 권한 설정 열기" (amber) |
| 스탬프 | "2026.12.07 · 노을" |
| 액세서리 | "Warm Daylight · 노을 · 12컷" |

### 09 현상소 빈 상태

| 요소 | 값 |
|---|---|
| 배경 | 메시 (흐림) |
| 빈 폴라로이드 스택 | 3장, 폭 150, 사진 160, −9° / +6° / −2°, 뒤 두 장 불투명도 75% |
| 문구 | "아직 현상한 컷이 없어요" 22 Bold, "셔터를 누르면 그날의 날씨와 함께 여기에 쌓여요" 15 secondary (가운데) |
| 버튼 | "카메라로 가기" amber 캡슐 180×50, camera 아이콘. 누르면 카메라 탭으로 전환 |

### 10 카메라 – iPhone SE (375×667)

| 요소 | 값 |
|---|---|
| 상태 바 | 20 |
| 툴바 | y20, 44 |
| 뷰파인더 | x56 y72, 263×350 (3:4) |
| 필름 다이얼 (축소) | gap 6. 선택 칩 padding 5/10/5/5, 스와치 20, 이름 12. 비선택 32 원, 스와치 18 |
| 스탬프 | y430 |
| 촬영 행 | y452, 높이 68, padding 0/28. 셔터 64 (원판 50), 프레임 버튼 48, 썸네일 슬롯 58 |
| 액세서리 + 탭 바 | x20 y528, 폭 335. 두 줄 액세서리 + 탭 바 = 131, 하단 inset 8 |
| 결과 | 잘리거나 가려진 글자 없음 |

## 5. 날씨 무드 MeshGradient (3×3, 행 우선)

- points: [0,0] [.5,0] [1,0] / [0,.5] [.62,.42] [1,.5] / [0,1] [.5,1] [1,1]
- 그 위에 ink 스크림을 덮는다: 위 #0E0C0B · 55% → 32% 지점에서 투명.

| 무드 | 9색 |
|---|---|
| 맑음 | #3A6EA5 #6E9BC9 #F2A776 · #2C4F7C #B98AA0 #E58F65 · #18263F #3B3550 #7A4A44 |
| 비 | #4A5A70 #5F7088 #3A4A66 · #2E3B52 #44536B #26324A · #151C2B #1E2738 #121826 |
| 노을 | #FF8A4C #E0626B #9B3F75 · #C8553D #8E3B6E #4B2A5E · #3A1E3F #2A1736 #170F22 |
| 밤 | #1C2541 #2E2A5C #4B2E6E · #121A33 #1F1D45 #2D1F4F · #0A0E1E #0E0F24 #140E26 |
| 흐림 | #6B7C8F #7F8E9E #5D6D80 · #4A5868 #5B6878 #435161 · #2A333E #323C48 #262E38 |
| 눈 | #93AECB #B5C8DD #8AA5C4 · #7F98B6 #9AB0C9 #7189A8 · #3E5270 #4D6280 #33465F |

화면별 무드: 현상소 = 맑음, 컷 상세 = 노을, 필름 랩 = 맑음, 빈 상태 = 흐림. 앱에서는 현재 날씨 무드를 따른다.

### 필름 다이얼 스와치 (2색 대각 그라데이션)

| 프리셋 | 색 |
|---|---|
| Warm Daylight | #FFC47A → #E0626B |
| Rainy Cool | #B7C4D2 → #4A566B |
| Night Cine 800 | #3DDBD9 → #FF4F8B |
| Mono Tri-X | #F4F4F4 → #1A1A1A |

## 6. 프리셋 CoreImage 파라미터 (시안 이미지 렌더에 쓴 값)

- 스크립트: `/private/tmp/claude-502/s/673524116580/scratchpad/scenes.swift`. 임시 폴더라 지워질 수 있다.
- 그레인: CIRandomGenerator → 회색 CIColorMatrix → CISoftLightBlendMode
- 비네트: CIVignette, radius 1.6

| 프리셋 | 파라미터 |
|---|---|
| Warm Daylight | CIColorMatrix r1.08 g1.0 b0.86, bias (+.02, +.005, −.01) · 채도 1.12 · 대비 1.02 · HighlightShadow highlight .75 · 그레인 .10 · 비네트 .6 |
| Rainy Cool | 매트릭스 r.88 g.97 b1.06, bias (+.05, +.06, +.08) (들린 블랙) · 채도 .68 · 대비 .88 · 그레인 .12 · 비네트 .7 |
| Night Cine 800 | 청록 bias (−.01, +.035, +.05) · 붉은 할레이션 (blur 22, 매트릭스 .55/.08/.06, screen 합성) · CIBloom r14 i.7 · 채도 1.05 · 대비 1.08 · 그레인 .26 (scale 1.6) · 비네트 .9 |
| Mono Tri-X | 채도 0 · 대비 1.35 · 밝기 −.02 · 그레인 .30 (scale 1.8) · 비네트 .9 |

## 7. 명세와 다른 점, 그 이유

1. **글꼴.** Pen 에서 SF Pro 와 SF Mono 를 쓸 수 없어 UI 는 Noto Sans KR, 스탬프는 JetBrains Mono 로 대체했다. 앱에서는 SF Pro (시스템) 와 SF Mono (`.monospaced`) 를 쓴다.
2. **아이콘.** SF Symbols 대신 lucide 아이콘을 썼다. 앱 대응:

   | lucide | SF Symbol |
   |---|---|
   | aperture | camera.aperture |
   | images | photo.stack |
   | film | film.stack |
   | sun | sun.max |
   | map-pin-off | location.slash |
   | image-plus | photo.badge.plus |

3. **액세서리의 🎞️ 이모지.** amber 원 안의 film 아이콘으로 바꿨다. 이모지는 렌더링 차이가 크고 amber 강조와 맞지 않아서다. 이모지를 그대로 쓰려면 아이콘 자리에 넣으면 된다.
4. **필름 다이얼.** 선택한 프리셋만 이름을 보이고, 나머지는 스와치 원으로 표시했다. 네 이름을 다 넣으면 뷰파인더 폭(SE 263pt)에서 글자가 잘리기 때문이다. 다이얼 항목에는 VoiceOver 라벨로 프리셋 이름을 단다.
5. **스탬프 미리보기 위치.** 뷰파인더 위에 겹치지 않고 뷰파인더 바로 아래 한 줄에 두었다. 사진을 가리지 않는다는 원칙을 따랐다.
6. **컷 상세의 탭 바.** push 상세 화면이라 탭 바를 숨겼다. 공유, 저장, 프레임 전환 버튼에 세로 공간이 필요하다.
7. **사진.** Generate 를 쓸 수 없는 환경이라, 장면 5종을 CoreGraphics 로 그리고 프리셋을 CoreImage 로 입혔다.
8. **설정의 Apple 날씨 표시.** Apple 로고 마크를 Pen 에서 그릴 수 없어 텍스트 "Apple 날씨" 와 아이콘으로 대신했다. 앱에서는 `WeatherService.attribution` 의 `combinedMarkLightURL` 과 `legalPageURL` 을 쓴다.
9. **이전 롤 표시.** 현상소의 이전 롤 하나를 글래스 "네거 슬리브" 카드(35mm 3컷)로 묶었다. 2열 폴라로이드와 리듬을 바꿔 깊이를 주려는 시안 제안이다. 날짜별 그룹 구조는 명세와 같다.
10. **좁은 폭의 스탬프.** 줄을 직접 나눴다(날짜·동네 / 기온·날씨). 글자 하나나 "·" 만 다음 줄로 넘어가는 어색한 줄바꿈을 막으려는 것이다. 말줄임은 쓰지 않았다.

## 8. 검증

- 화면 00–11 모두 `Get(...).problems` 0건이고 placeholder 플래그를 해제했다.
- 남은 경고는 하나다: 꺼 둔 노드(accLine2, Memo, Stamp)에 대한 "fill_container not inside flexbox". 부모는 세로 flex 다. Pen linter 가 비활성 노드를 잘못 잡은 것으로 보이며, 레이아웃에는 영향이 없다.
- 기본 글자 크기에서 402×874, 375×667 모두 잘리거나 바에 가려진 글자가 없다. 접근성 확대 글자 크기는 검증하지 않았다.
