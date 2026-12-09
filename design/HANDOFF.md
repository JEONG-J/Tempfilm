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
| 12 | 카메라 – 날씨 필름 제안 (1단계) | j3DfzJ | 402×874 | exports/12-camera-weather-suggestion.png |
| 13 | 카메라 – 날씨 필름 제안 SE (1단계) | ERpI3 | 375×667 | exports/13-camera-weather-suggestion-se.png |
| 14 | 현상 완료 프리뷰 SE (1단계) | C0whEU | 375×667 | exports/14-result-preview-se.png |
| 15 | 1단계 상태 보드 (각인 케이스 · 내보내기 · 제안) | eEhTC | 1656×2116 | exports/15-phase1-states-board.png |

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
| 스탬프 미리보기 (카메라) 기온 | SF Mono 15 / Semibold, amber | `.stamp(15, .semibold)` |
| 스탬프 미리보기 (카메라) 세부 | SF Mono 12 / Medium, amber | `.stamp(12)` |
| 컷 각인 | 기온 크게 + 세부 2줄. 값은 사진 폭 기준 unit(u)이라 §9.1 을 본다 | CoreGraphics (`FilmRenderer`) |

모든 텍스트는 `lineLimit` 없이 줄바꿈을 허용한다. 좁은 폭에서는 `ViewThatFits` 로 한 줄 → 두 줄로 바꾼다.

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
| 스탬프 미리보기 | y614, 높이 20. amber 점 5 + "12°C" SF Mono 15 Semibold + "창천동 · 맑음 · 2026.12.07" SF Mono 12 Medium, 모두 amber, 가운데 정렬. 폭이 모자라면 기온 + 세부 2줄 VStack 으로 바꾼다 |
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
| 버튼 영역 | x20 y696, 폭 362, gap 12, 전체 높이 120 (하단 y816) |
| 주 버튼 | "스토리용 9:16으로 공유": amber 채움, 캡슐, 높이 52, ink 17 Semibold, 공유(square.and.arrow.up) 아이콘. 시스템 공유 시트를 연다 (`ExportedCut(layout: .story)`). 앱은 앰버 틴트 글래스 (§9.2) |
| 보조 버튼 | 글래스 타일 3개, HStack gap 8, 각 fill, 높이 56. 아이콘 18 위 + 라벨 13 Semibold. "사진 앱에 저장"(download, 저장 후 "저장됨") · "원본 공유"(photo, `.original`) · "계속 찍기"(camera). 앱은 캡슐 모양 (§9.2) |
| SE | 화면 14. 컷 폭 240, 버튼 영역 x20 y531 폭 335. 앱은 컷 폭이 고정이 아니라 남은 높이에 맞춰 줄어든다 (§9.5) |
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
| 시트 | x8, 폭 386, 하단 inset 8 (y201–866), radius 38 |
| 시트 채움 | #1B1816 · 88% + 블러 30 + 글래스 테두리 |
| 시트 여백 | padding 8/20/24/20, gap 16 |
| 그래버 | 36×5 |
| 헤더 | "필름 교체" 20 Bold + 닫기 글래스 원형 36 |
| 날씨 요약 | surface-cell r20, padding 14, 세로 gap 12. 위: 40 원 아이콘 + "창천동 · 12°C · 맑음" 16 Semibold / "오후 3:20 갱신" 13 secondary. 그 아래 hairline 1 |
| 제안 행 | 스와치 20 원 + "맑은 날엔 Warm Daylight" 14 Semibold (fill, 줄바꿈 허용) + 오른쪽 버튼. 제안 ≠ 현재면 "장착" (필름 랩 장착 버튼과 같음, 누르면 장착), 같으면 "장착됨" (amber + ink 체크). 06 은 장착됨, 장착 가능 상태는 보드 15. 앱은 실제 날씨가 있을 때만 hairline 과 이 행을 그린다 (위치 거부·날씨 실패면 없음) |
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
| 스탬프 | 날씨 없음: "노을" 시스템 14 Semibold amber (기온 자리) + "2026.12.07" SF Mono 12 |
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
| 스탬프 | y430–450 (촬영 행 452 위) |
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
10. **좁은 폭의 스탬프 (1단계에서 바뀜).** 각인은 [기온 크게] + [세부 2줄: 동네 / 날씨 · 날짜] 블록이다. 세부를 처음부터 두 줄로 나눠 "·" 하나만 넘어가는 줄바꿈이 생기지 않는다. 긴 동네 이름은 `.hangulWordPriority` 로 단어 단위 줄바꿈 → 그래도 넘치면 세부 글자만 줄인다(§9.1). 말줄임은 쓰지 않는다.

## 8. 검증

- 화면 00–11 모두 `Get(...).problems` 0건이고 placeholder 플래그를 해제했다.
- 남은 경고는 하나다: 꺼 둔 노드(accLine2, Memo, Stamp)에 대한 "fill_container not inside flexbox". 부모는 세로 flex 다. Pen linter 가 비활성 노드를 잘못 잡은 것으로 보이며, 레이아웃에는 영향이 없다.
- 기본 글자 크기에서 402×874, 375×667 모두 잘리거나 바에 가려진 글자가 없다. 접근성 확대 글자 크기는 검증하지 않았다.
- 1단계(2026-12-07): 화면 12–15 와 수정한 01·02·03·04·06·08·09·10 도 `problems` 0건, placeholder 해제, 저장 후 PNG 를 다시 내보냈다. 05·07 은 바뀐 픽셀이 없다.

## 9. 1단계 변경 (2026-12-07)

범위는 세 가지다: (a) 기온 중심 각인, (b) 현상 완료 프리뷰의 스토리 공유 강조, (c) 원탭 날씨 필름 제안. 도감·월간 회고·위젯·친구 공유는 범위 밖이다. 상태별 시안은 보드 15 에 모았다.

### 9.1 (a) 기온 중심 각인

모든 값은 unit `u = 사진 폭 / 100` 이다 (지금 `FilmRenderer` 와 같은 기준). 글꼴은 시스템 글꼴만 쓰고 CoreGraphics 로 그린다.

| 요소 | 값 |
|---|---|
| 각인 블록 | [기온] gap 2.4u [세부 2줄, 줄 간격 0.8u], 세로 가운데 정렬 |
| 기온 | `UIFont.monospacedSystemFont(ofSize: T·u, weight: .semibold)`. T = 폴라로이드 12 · 35mm 11 · 없음 10. 줄이지 않는다 ("-12°C" 는 12u 에서 약 36u 폭) |
| 세부 | monospaced 4u medium. 1줄 동네, 2줄 "맑음 · 2026.12.07". 동네가 없으면 1줄 날씨, 2줄 날짜 |
| 세부 색 | 폴라로이드 paperInk 75% · 35mm amber 80% · 없음 paper 90% + 그림자 (blur 1u, 검정 60%) |
| 기온 색 | 폴라로이드 paperInk · 35mm amber · 없음 paper + 그림자 |
| 긴 동네 이름 | `lineBreakStrategy = .hangulWordPriority` 로 단어 단위 줄바꿈. 한 단어가 그래도 넘치면 세부만 ×0.92 씩 줄여 최소 3.0u 까지 |
| 날씨 없음 | 기온 자리에 무드 태그 라벨 (시스템 글꼴 semibold, 0.5·T u, 기온과 같은 색). 세부는 날짜 한 줄. 폴라로이드 띠는 이때도 최소 24u 다 (보드 15 는 더 낮게 그렸다) |
| 마이너스 | "-" 를 그대로 쓴다 (`temperatureText` 그대로) |

프레임별 배치:

| 프레임 | 배치 |
|---|---|
| 폴라로이드 | 여백 6u, 블록은 왼쪽 정렬. 메모가 있으면 블록 위에 시스템 4.2u medium (paperInk 80%), 줄 제한 없이 줄바꿈하고 띠가 늘어난다. 띠 = max(24u, 메모 높이 + 2u + 블록 높이 + 10u). 메모는 지금처럼 폴라로이드에만 그린다 |
| 35mm | 지금 순서 유지 (사진 → 아래 퍼포레이션 → 각인). 블록은 퍼포레이션 줄 1u 아래. 아래 여백 = perfBand + 블록 높이 + 4u |
| 없음 | 오른쪽 아래, 가장자리에서 4u. [세부(오른쪽 정렬)][기온] 순서 |
| 내보내기 | 코드 변경 없음. 각인이 들어간 컷 전체를 스토리 1080×1920 · 피드 1080×1350 안에 84% 로 맞추므로 잘리지 않는다 (보드 15) |

- 제안하는 `CutInfo` 추가: `stampHero` (기온 또는 무드 라벨), `stampDetailLines` (세부 2줄).
- 현상소 썸네일(사진 폭 약 90–143pt)에서 기온이 약 10–17pt 라 읽힌다 (화면 03).
- 카메라 스탬프 미리보기도 같은 위계로 바꿨다 (§4 01·08·10).

### 9.2 (b) 현상 완료 프리뷰

- 주 동작: "스토리용 9:16으로 공유" amber 캡슐 52, 전체 폭. 시스템 공유 시트를 열 뿐이라 "인스타그램에 올리기" 같은 문구는 쓰지 않는다. 앱은 `.glassProminent` 가 아니라 `.glassEffect(.regular.tint(.amber).interactive(), in: .capsule)` 이다.
- 보조 동작: 글래스 타일 3개 (높이 56, gap 8, 아이콘 18 + 라벨 13 Semibold) — "사진 앱에 저장" / "원본 공유" / "계속 찍기". 앱은 `GlassEffectContainer(spacing: 0)` 안의 캡슐 모양 글래스다.
- 전체 높이 120 = 52 + 12 + 56. 402 폭은 y696–816, SE(375×667)는 y531–651. 타일 폭이 SE 에서 106 이라 가장 긴 라벨 "사진 앱에 저장"(78)이 한 줄로 들어간다.

### 9.3 (c) 원탭 날씨 필름 제안

- 표시 조건: 실제 날씨(`weather.snapshot`)가 있고 `mood.suggestedPreset != 현재 프리셋` 이며 닫은 무드가 아닐 때 (`WeatherMood.chipPreset(current:dismissed:)`). 위치 거부·날씨 실패로 무드 태그만 있을 때와 카메라를 못 쓰는 상태(권한 거부·실패)에서는 숨긴다.
- 위치: 뷰파인더 안, 가로 가운데, 다이얼 영역 위 8pt (402: 하단 y420, 다이얼 y428 / SE: 하단 y290, 다이얼 y298). 사진 가운데와 다이얼·셔터·스탬프 미리보기를 가리거나 밀지 않는다.
- 칩: 글래스 캡슐, padding 5/5/5/6, gap 8. 스와치 24 원 → 문구 → "장착" 버튼 (glass-fill-strong, padding 7/12, 13 Semibold) → 닫기 × (28 원, 아이콘 14 secondary, 터치 영역 44).
- 문구: 한 줄 "비 오는 날엔"(13 Regular secondary) + "Rainy Cool"(13 Semibold). 폭이 모자라면 `ViewThatFits` 로 두 줄 (리드 11 / 이름 13). 402 = 272×43 한 줄, SE = 202×45 두 줄.
- 닫기: 그 무드는 앱을 다시 실행할 때까지 숨긴다 (`CameraScreen` 의 `@State dismissedMoods`, 저장하지 않음).
- 시트: 날씨 요약 카드 안 제안 행 (§4 06). 캡션에서 "· 맑은 날엔 …" 을 뺐다. 칩과 같이 실제 날씨가 있을 때만 보이고, 무드 태그만으로 추천하는 문구는 없다.

### 9.4 신규 토큰

없다. 기존 amber · paperInk · paper · glass-fill(-strong) · hairline · surface-cell 만 썼다.

### 9.5 구현과 시안의 차이 (2026-12-07)

코드를 기준으로 한다. 시안은 고치지 않았다.

- 주 버튼·보조 타일의 모양은 §9.2 대로 앰버 틴트 `glassEffect` 와 캡슐이다.
- 칩·시트 제안 행은 실제 날씨가 있을 때만 보인다 (§9.3, §4 06).
- 글자 크기는 Dynamic Type 스타일(`.footnote`, `.headline` 등)이라 시안 값과 약 1pt 다를 수 있다.
- SE 결과 화면의 컷 크기는 고정 240 이 아니라 남은 공간에 따라 바뀐다 (`ResultPreview` 의 `.frame(maxWidth: 296)` + `.frame(maxHeight: .infinity)`).
- 날씨 없는 폴라로이드의 하단 띠는 최소 24u 다 (§9.1).
- 시안 06 의 "이 롤 12컷 남음" 표시와 비율 캡슐 아이콘은 1단계 범위 밖이라 넣지 않았다.
- 뷰파인더 컨트롤과 결과 화면 보조 타일은 `GlassEffectContainer(spacing: 0)` 로 묶는다.

## 10. 카메라 화면 정리 · 필름 12종 (2026-12-09)

카메라 정리 시안 제안서 `design/2026-12-09-camera-simplify-proposal.md` 의 값이 코드에 반영됐다. 기준 설계는
`docs/superpowers/specs/2026-12-09-camera-simplify-film-expansion-design.md` 다. 이 반영으로 §4 의 01·08·10 카메라(툴바 날씨 배지,
뷰파인더 위 플래시·비율, 필름 다이얼, 프레임 버튼), 하단 액세서리의 날씨 문구, 06 시트의 "최근 컷", 05 필름 랩의 기본값 카드,
§9.3 의 제안 칩은 앱에서 빠졌다. 지금의 필름 12종 스와치, 필름 바·계열 머리글·말풍선·각인 줄 규격은 `docs/claude/design-system.md`,
화면 구성과 첫 실행 흐름은 `docs/claude/architecture.md` 를 본다. 위 §1–§9 의 값은 이번 반영 전 기준이며, 코드와 다르면 코드를 따른다.
