# 카메라 화면 정리 · 첫 사용자 안내 · 필름 확장 설계

- 작성: 제옹(euijjang97) · 2026-12-09
- 상태: 초안. "내 판단(사용자 확인 필요)" 표시 항목은 9.1 에 모아 두었다. 확인 전에는 6·7장의 U1·U2 만 착수할 수 있다.
- 기준 문서: `docs/superpowers/specs/2026-12-07-tempfilm-design.md`(의도·비목표), `design/HANDOFF.md`(시안 값), `docs/claude/*.md`(규칙)
- 범위: 설계만. 이 문서로 제품 코드는 바뀌지 않았다.

받은 피드백은 세 가지다.

1. UI 가 너무 많이 노출돼서 어지럽고 잘 모르겠다.
2. 첫 사용자가 앱을 어떻게 쓰는지 모를 것 같다.
3. 필름 개수 등 요소를 늘려서, 여러 가지를 해 보며 사진 찍는 재미가 있어야 한다.

1번과 3번은 서로 당긴다. 고를 것을 늘리면 화면이 다시 복잡해진다. 이 설계는
**카메라 화면에서는 찍는 일만 남기고, 다양함은 필름 한 축에만 깊게 넣어 한 곳(필름 시트)에서 고르게** 하는 것으로 둘을 같이 푼다.

---

## 0. 현황 검증

전달받은 현황을 코드로 다시 확인했다. 맞는 것은 그대로 두고 틀리거나 빠진 것만 적는다.

| 전달받은 내용 | 확인 결과 | 근거 |
|---|---|---|
| 카메라 화면 터치 요소 약 14개 | 대체로 맞다. 다이얼을 1개로 세면 13개, 칩별로 세면 16개다. 내역: 날씨 배지, 설정, 플래시, 비율, 제안 칩(장착·닫기 2개), 다이얼(칩 4), 최근 컷, 셔터, 프레임, 하단 액세서리, 탭 3 | `CameraScreen.swift:73-81, 147-195, 275-306`, `RootView.swift:35-57` |
| 각인 미리보기도 조작 요소 | 틀림. 표시 전용이다(`accessibilityElement(children: .ignore)`, 버튼 아님) | `CameraScreen.swift:245-273` |
| 필름 선택 4곳 | 맞다(다이얼, 제안 칩, 교체 시트, 필름 랩). 시트 안에 제안 행과 타일이 따로 있어 터치 면으로는 5곳 | `FilmDial.swift`, `CameraScreen.swift:197-241`, `FilmSwapSheet.swift:43, 119-144`, `FilmLabScreen.swift:30` |
| 날씨 표시 3곳 | 맞다(배지, 각인 줄, 액세서리). 추가 중복: 날씨 배지(ready)와 설정 버튼이 같은 설정 시트를 연다 | `CameraScreen.swift:75, 79`, `BottomAccessory.swift:31-37` |
| 온보딩 없음 | 맞다. 더 나쁜 점: 첫 실행 때 위치 알림과 카메라 알림이 아무 설명 없이 거의 동시에 뜬다 | `RootView.swift:69, 77-87`(위치), `CameraScreen.swift:82`(카메라), `LiveCameraFeed.swift:34`, `LocationWeatherService.swift:105` |
| 프레임 버튼 설명 없음 | 맞다. 보이는 글자가 없고 VoiceOver 힌트만 있다 | `CameraScreen.swift:288-300` |
| 렌더러에 할레이션 헬퍼가 있다 | 틀림. 헬퍼는 `matrix`·`colorControls`·`grain`·`vignette` 넷뿐이다. 할레이션·블룸·하이라이트 조정은 case 안에 직접 써 있다 | `FilmRenderer.swift:52-80, 280-325` |
| 프리셋을 늘리면 저장 호환이 걱정 | case **추가**는 안전하다. 기존 rawValue 를 바꾸거나 지우는 것만 위험하다(5.5) | `Shot.swift:18`, 5.5 의 실험 |
| 다이얼은 4종 전제 | 맞다. 교체 시트의 스크롤 맞춤도 4종 전제다 | `FilmDial.swift:29`, `FilmSwapSheet.swift:71` |

추가로 찾은 것.

- **`WeatherMood.sunset` 은 실제 날씨로는 나오지 않는다.** `WeatherSnapshot.mood` 는
  `isDay ? condition.mood : .night` 이고 `SkyCondition` 은 sunset 으로 가지 않는다(`Weather.swift:41-48, 78`).
  sunset 은 무드 태그를 손으로 골랐을 때만 생긴다. 노을용 필름 추천은 이 사실을 전제로 설계했다(5.3).
- **프레임과 비율은 이미 두 군데서 바꾼다.** 카메라의 버튼과 필름 랩의 "기본값" 카드가 같은 `@AppStorage` 를 쓴다
  (`FilmLabScreen.swift:83, 88`). 무드 태그도 날씨 배지 메뉴와 필름 랩 칩 두 곳이다.
- **견본 이미지에 캐시가 없다.** `FilmRenderer.sample` 은 부를 때마다 JPEG 를 읽고 필터를 돌린다
  (`FilmRenderer.swift:437-443`, `CutView.swift:186`). 4종일 때는 괜찮았지만 12종 시트에서는 열 때마다 12번 돈다.
- **저장된 JPEG 에는 필터가 이미 구워져 있다.** `Shot.preset` 은 표시용 메타데이터다. 레시피를 고쳐도 옛 컷은 변하지 않는다.

---

## 1. 의도 · 목표 · 비목표 · 안티 목표

### 1.1 의도

기존 명세의 의도("편집 없이 켜서 찍으면 컷이 완성된다")는 그대로다. 여기에 두 가지를 더한다.

- 처음 켠 사람이 **설명을 읽지 않고도** 찍을 수 있고, 찍기 전에 "이 한 줄이 사진에 새겨진다"는 것을 안다.
- 찍을 때마다 **"오늘은 어떤 필름으로 찍지"** 를 고르는 재미가 있다. 고를 필름이 충분히 많고, 서로 확실히 다르고, 날씨와 엮여 있다.

### 1.2 목표(확인할 수 있는 기준)

| 번호 | 목표 | 확인 방법 |
|---|---|---|
| G1 | 카메라 화면에 늘 보이는 터치 요소는 탭 바를 빼고 4개 이하 | SE·Pro Max 캡처에서 세기 |
| G2 | 설명 없이 뜨는 권한 알림 0개. 첫 실행에서 "시작하기" 한 번, 권한 응답, 셔터 한 번이면 첫 컷이 나온다 | 앱 삭제 후 첫 실행 |
| G3 | 필름 12종, 3계열. 날씨가 어떻든 추천 1종과 그 날씨 계열 4종이 시트 맨 위에 보인다 | `-weatherMood` 5가지로 캡처 |
| G4 | 같은 값을 바꾸는 곳: 필름 2곳(고르는 시트, 알아보는 필름 랩), 그 밖의 값은 1곳 | 3.3 의 표 |
| G5 | SE 기본 글자 크기에서 글자 잘림 0 | 8.1 의 화면 목록 전부 캡처 |

### 1.3 비목표

- 기존 명세의 비목표 유지: 보정 슬라이더, 계정, 서버, 동영상, 렌즈 전환 UI, 결제.
- 프레임 종류·비율 추가(5.6 에서 판단, 2차 후보).
- 수집·업적·통계 화면(2차 후보).
- 일몰 시각 판정, 추천 필름의 날짜별 순환(2차 후보).
- Dynamic Type 접근성 크기 대응 검증(저장소 규칙대로 요청이 있을 때만).

### 1.4 안티 목표(하면 실패로 본다)

- 다양함을 **카메라 화면의 컨트롤을 늘려서** 만든다.
- 여러 장을 넘기는 튜토리얼을 만든다.
- 재미를 인위적인 제약으로 만든다: 필름 잠금, 컷 수 소진, 현상 대기 시간. 기존 의도("켜서 찍으면 완성")와 충돌한다.
- 필름 수만 늘리고 견본에서 서로 구분되지 않는다.
- 옮긴 컨트롤이 어디로 갔는지 찾을 수 없다.

---

## 2. 접근안과 추천

### 2.1 '재미'의 종류 — 내 판단(사용자 확인 필요)

'재미'가 무엇인지는 답을 받지 못했다. 후보는 셋이다.

| 종류 | 내용 | 판단 |
|---|---|---|
| 룩 갈아 끼우기 | 같은 장면을 필름을 바꿔 가며 찍어 보고, 날씨에 맞는 필름을 발견한다 | **1차 중심.** 피드백 문장("여러 가지를 해 보며")과 가장 가깝고, 앱의 정체성(날씨·기온)과 바로 이어지며, 저장 구조를 바꾸지 않는다 |
| 가벼운 수집 | 필름별 컷 수, 아직 안 써 본 필름 표시 | 2차 후보. `Shot.preset` 으로 계산할 수 있어 싸지만, 1차의 화면 정리가 끝난 뒤 반응을 보고 넣는다 |
| 기다림·제약 | 롤을 다 써야 현상, 현상 대기, 잠금 해제 | 하지 않는다(안티 목표). 범위도 크다 |

### 2.2 접근안

| 안 | 내용 | 좋은 점 | 나쁜 점 |
|---|---|---|---|
| A. 정리만 | 카메라 화면 감량과 안내만 하고 필름은 4종 유지 | 가장 작다 | 피드백 3번을 풀지 못한다 |
| **B. 한 진입점 + 날씨 계열 필름** | 카메라에는 찍는 것만 남긴다. 필름은 필름 바 → 시트 한 곳에서 고르고, 12종을 날씨 계열 3개로 묶는다. 촬영 옵션은 메뉴 하나로 모은다 | 세 피드백을 같이 푼다. 새 화면이 없다(기존 시트·랩 재사용). 저장 구조 변경 없음 | 필름을 바꾸는 데 탭이 한 번 더 든다(다이얼 삭제). 플래시가 메뉴 안으로 들어간다 |
| C. 카메라 안 2단 다이얼 | 다이얼을 계열 → 필름 2단으로 키워 뷰파인더 위에 둔다 | 필름 전환이 가장 빠르다 | 화면이 지금보다 더 복잡해진다. SE 폭(다이얼 약 234pt)에서 12종 이름이 들어갈 자리가 없다 |

### 2.3 추천: B

이유는 세 가지다.

1. 어지러움의 원인은 요소 수보다 **같은 일을 하는 곳이 여러 개**라는 점이다(필름 4곳, 날씨 3곳, 프레임·비율 2곳, 설정 2곳).
   B 는 중복을 지워서 줄이므로 기능을 잃지 않는다.
2. 필름을 12종으로 늘리면 카메라 위 다이얼은 어차피 못 쓴다. 시트를 유일한 선택기로 정하면 구조가 12종 이후에도 버틴다
   (계열 하나를 더하면 섹션 하나가 늘 뿐이다).
3. 다이얼이 주던 "바로 바꿔 보는 맛"은 시트로 옮길 수 있다. 지금도 시트에서 타일을 누르면 시트가 닫히지 않고 바로 장착되며
   (`FilmSwapSheet.swift:192-193`), 시트가 중간 높이일 때 위쪽으로 뷰파인더가 보인다. 시트를 연 채 여러 필름을 눌러 보는 것이 "해 보는 곳"이 된다.

---

## 3. 카메라 화면 정리안

### 3.1 요소별 처리

| 번호 | 지금 있는 요소 | 처리 | 갈 곳 · 이유 |
|---|---|---|---|
| 1 | 툴바 날씨 배지 | 삭제 | ready 일 때의 동작(설정 시트 열기)은 설정 버튼과 중복. "날씨 읽는 중" 문구와 무드 태그 메뉴는 각인 줄로 옮긴다(3.4) |
| 2 | 툴바 설정 버튼 | 이동 | 촬영 옵션 메뉴 맨 아래 "설정". 툴바가 비므로 카메라 탭의 내비게이션 바를 숨긴다 |
| 3 | 플래시 버튼 | 이동 | 촬영 옵션 메뉴의 토글. 켜져 있으면 옵션 버튼에 표시(3.2) |
| 4 | 비율 버튼 | 이동 | 촬영 옵션 메뉴 |
| 5 | 제안 칩의 장착 | 삭제 | 필름 바의 둘째 줄 문구와 시트의 "오늘의 필름"이 대신한다(3.5) |
| 6 | 제안 칩의 닫기 | 삭제 | 가릴 것이 없으니 닫을 것도 없다. `dismissedMoods` 상태도 같이 지운다 |
| 7 | 필름 다이얼(칩 4) | 삭제 | 필름 바 → 필름 시트 |
| 8 | 각인 미리보기 | 유지 | 카메라 화면의 **유일한 날씨 표시**. 평소에는 표시 전용, 날씨를 못 읽을 때만 무드 태그 메뉴가 된다 |
| 9 | 최근 컷 | 유지 | 그대로 |
| 10 | 셔터 | 유지 | 그대로 |
| 11 | 프레임 순환 버튼 | 이동 | 촬영 옵션 메뉴(이름이 보이는 선택). 그 자리에 촬영 옵션 버튼을 둔다 |
| 12 | 하단 액세서리 | 유지, 역할 변경 | **필름을 바꾸는 유일한 진입점**(이하 "필름 바"). 날씨 문구를 뺀다 |
| 13–15 | 탭 3개 | 유지 | 그대로 |
| 신규 | 촬영 옵션 버튼 | 추가 | 프레임 버튼이 있던 자리 |

결과: 늘 보이는 터치 요소는 **최근 컷, 셔터, 촬영 옵션, 필름 바** 4개와 탭 3개다. 뷰파인더 위에는 컨트롤이 없다.

### 3.2 옮긴 컨트롤이 가는 곳 — 촬영 옵션 메뉴

시스템 `Menu` 하나다. 저장소에 같은 패턴이 이미 있다(`WeatherBadge.swift:32-46` 의 `Menu` + inline `Picker`).

```
촬영 옵션 (slider.horizontal.3)
├ 프레임      폴라로이드 · 35mm · 없음        Picker(.inline), FrameStyle.label / symbol
├ 비율        3:4 · 4:5                       Picker(.inline), AspectRatio.label
├ 플래시      켬/끔                           Toggle, camera.isFlashOn
└ 설정                                         Button → isSettingsPresented = true
```

- `Menu` 를 고른 이유: 항목마다 이름이 보여 "이 아이콘이 뭔지 모르겠다"가 사라지고, 글자 잘림·접근성·Liquid Glass 를 시스템이 처리하며,
  새 화면이나 새 상태가 없다. 직접 만든 펼침 패널은 뷰파인더를 다시 가린다.
- 플래시가 켜져 있는데 화면에서 안 보이면 원치 않는 플래시가 터진다. **켜진 동안에는 옵션 버튼에 상태가 보여야 한다**
  (표시 방법은 시안에서 정한다. 색만 바꾸는 것은 부족하다). VoiceOver 값으로도 "플래시 켜짐"을 읽는다.
- 프레임은 카메라에서 현재 값이 보이지 않게 된다. 받아들일 수 있는 이유: 프레임은 저장본에 굽지 않아 찍은 뒤 컷 상세에서 바꿀 수 있고
  (`FilmOptions.swift` 의 `FrameStyle` 주석, `CutDetailScreen`), 결과 화면 머리글에 프레임 이름이 나온다(`ResultPreview.swift:168`).
- 비율은 뷰파인더 모양이 곧 표시다.

### 3.3 중복 제거 방침

원칙: **값 하나는 한 곳에서만 바꾼다.** 필름만 예외로 "고르는 곳"과 "알아보는 곳" 두 곳을 둔다.

| 값 | 지금 바꾸는 곳 | 정리 후 |
|---|---|---|
| 필름 | 다이얼, 제안 칩, 시트(제안 행·타일), 필름 랩 | 필름 시트(고르기), 필름 랩(알아보고 장착) |
| 프레임 | 카메라 버튼, 필름 랩 기본값 카드 | 촬영 옵션 메뉴. 찍은 컷의 프레임은 지금처럼 컷 상세 |
| 비율 | 카메라 버튼, 필름 랩 기본값 카드 | 촬영 옵션 메뉴 |
| 플래시 | 카메라 버튼 | 촬영 옵션 메뉴 |
| 무드 태그 | 날씨 배지 메뉴, 필름 랩 칩 | 각인 줄 메뉴(날씨를 못 읽을 때만 나타남) |
| 설정 진입 | 날씨 배지, 설정 버튼 | 촬영 옵션 메뉴의 "설정" |

따라서 필름 랩의 "기본값" 카드는 없앤다(내 판단, 사용자 확인 필요). 필름 랩은 12종을 계열별로 읽는 도감이 된다.
교체 시트의 "최근 컷 4개"도 없앤다. 필름 고르기와 관계가 없고, 카메라의 최근 컷과 현상소 탭이 같은 일을 한다.

### 3.4 각인 · 날씨 표시 통합

카메라 화면에서 날씨가 보이는 곳은 각인 줄 하나다. 이 줄이 "찍으면 사진에 이렇게 새겨진다"를 보여 주므로 날씨 표시와 결과 예고를 겸한다.

| 날씨 상태 | 각인 줄 | 조작 |
|---|---|---|
| ready | `● 12°C  창천동 · 맑음 · 2026.12.09` (지금과 같음) | 없음 |
| loading | 지금처럼 무드 태그 기준 미리보기를 보여 주되 "날씨 읽는 중"을 덧붙인다 | 없음 |
| denied | `● 맑음 무드 · 2026.12.09` + 펼침 표시 | 메뉴: 무드 6종, "위치 권한 설정 열기" |
| failed | 위와 같음 | 메뉴: 무드 6종, "날씨 다시 읽기"(`weather.refresh(force: true)`) |

- 날씨 배지의 메뉴(`WeatherBadge.swift:32-46`)와 머리글 문구(`menuHeader`)를 그대로 옮긴다.
- 각인 줄은 지금의 `ViewThatFits`(한 줄 → 여러 줄) 구조를 유지한다. 줄이 길면 줄을 바꾸고 자르지 않는다.
- 필름 바에서는 날씨 문구를 뺀다. 필름 시트 안의 "오늘의 필름" 카드는 시트를 열었을 때만 보이므로 중복으로 치지 않는다.

### 3.5 필름 바(하단 액세서리)

| 상태 | 문구 |
|---|---|
| 평소 | `{필름 이름} · 오늘 {n}컷`. 좁으면 두 줄(이름 / 오늘 n컷) |
| 날씨 추천이 지금 필름과 다를 때 | 첫 줄 `{필름 이름}`, 둘째 줄 `{suggestionLead} {추천 필름 이름}` (예: "비 오는 날엔 Rainy Cool") |
| 현상 중 | 지금과 같음("현상 중…"과 진행 막대) |

- 버튼은 여전히 하나이고 누르면 필름 시트가 열린다. 추천은 문구로만 알리고 따로 누를 것을 만들지 않는다.
- 왼쪽 아이콘은 지금의 `film` 심벌 대신 **현재 필름의 스와치**를 쓰는 것을 제안한다. 다이얼이 하던 "지금 끼운 필름이 색으로 보인다"를 이어받는다(시안에서 확정).
- 필름 바는 지금처럼 세 탭 모두에 보인다(`RootView.swift:56`).

### 3.6 화면 스케치

SE(375×667) 기준. 숫자는 시안에서 정한다.

```
(내비게이션 바 없음)
┌─────────────────────────────────┐
│                                 │
│                                 │
│            뷰파인더             │
│          (컨트롤 없음)          │
│                                 │
│   ┌ 안내 말풍선(해당할 때만) ┐  │
└─────────────────────────────────┘
   ● 12°C  창천동 · 맑음 · 2026.12.09        ← 각인 줄(표시 전용)

  (최근 컷)        ( 셔터 )        (옵션)

┌ ◐ Warm Daylight · 오늘 3컷           ⌃ ┐   ← 필름 바(시스템 액세서리)
└─────────────────────────────────┘
[    카메라    |    현상소    |    필름 랩    ]
```

날씨 추천이 다를 때의 필름 바.

```
┌ ◐ Warm Daylight                      ⌃ ┐
│   비 오는 날엔 Rainy Cool               │
└─────────────────────────────────┘
```

내비게이션 바와 다이얼이 빠지므로 SE 에서 뷰파인더가 지금(263×350)보다 커진다. 얼마나 커지는지는 캡처로 잰다.

---

## 4. 첫 사용자 안내

페이지를 넘기는 튜토리얼은 만들지 않는다. **시작 카드 한 장**(권한을 묻기 전 설명)과 **말풍선 두 개**(필요한 순간에 하나씩)가 전부다.

### 4.1 첫 실행 흐름

```
앱 실행 → 시작 카드(카메라·날씨는 아직 시작하지 않음)
        → [시작하기]
        → 카메라 권한 알림 → 응답
        → 위치 권한 알림 → 응답
        → 카드 사라짐, 카메라 화면 + 말풍선 ①
        → 첫 셔터 → 결과 화면 → 닫기 → 말풍선 ②
```

- 권한 순서는 카메라 다음 위치다. 카메라가 없으면 앱을 쓸 수 없고, 위치는 거절해도 무드 태그로 찍을 수 있기 때문이다.
- 사진 추가 권한은 지금처럼 첫 저장 때 묻는다.
- 위치를 거절하면 각인 줄이 무드 태그 메뉴가 된다(3.4). 카메라를 거절하면 지금의 "카메라를 쓸 수 없어요" 화면이 나온다(`CameraScreen.swift:131-145`).

시작 카드 문구(제안, 시안에서 다듬는다).

- 제목: `찍는 순간의 온도를 사진에 새겨요`
- 본문: `카메라로 찍으면, 지금 있는 동네의 기온과 날씨를 읽어 사진 아래에 남겨요.`
- 보조: `위치는 동네 이름과 날씨를 읽는 데만 써요. 허용하지 않아도 무드 태그로 찍을 수 있어요.`
- 버튼: `시작하기`

### 4.2 말풍선

위치는 둘 다 뷰파인더 아래쪽 안(다이얼이 있던 자리)이다. 한 번에 하나만 보인다.

| 단계 | 문구 | 보이는 조건 | 사라지는 조건 |
|---|---|---|---|
| ① `stamp` | `셔터를 누르면 아래 한 줄이 사진에 새겨져요` | 시작을 마쳤고, 단계가 `stamp` 이고, 카메라가 `running` 이고, 결과 화면이 없을 때 | 말풍선을 누르거나 셔터를 누르면 → `film` |
| ② `film` | `필름을 갈아 끼우면 색이 달라져요. 맨 아래 필름 바를 눌러 보세요` | 단계가 `film` 이고, 저장된 컷이 1개 이상이고, 결과 화면이 닫혔고, 현상 중이 아닐 때 | 말풍선을 누르거나 필름 시트를 열면 → `done` |

- 촬영 옵션 버튼에는 말풍선을 달지 않는다. 메뉴를 열면 항목마다 이름이 있다.
- 말풍선은 글자를 줄 바꿈으로 다 보여 주고, VoiceOver 에서는 "안내, 닫기" 버튼으로 읽힌다.

### 4.3 다시 보기와 저장 키

- 설정 시트에 "안내 다시 보기" 행을 넣는다. 누르면 단계를 `stamp` 로 되돌리고 시트를 닫는다. 권한은 다시 묻지 않는다.
- 저장 키 두 개를 `StorageKey` 에 더한다.

| 키 | 타입 | 기본값 | 뜻 |
|---|---|---|---|
| `hasStarted` | `Bool` | `false` | 시작 카드를 지났는가. `false` 인 동안 카메라와 날씨를 시작하지 않는다 |
| `coachStep` | `CoachStep`(String enum: `stamp`, `film`, `done`) | `stamp` | 다음에 보일 말풍선 |

### 4.4 구현 방식 판단

- 직접 만든다(말풍선 뷰 하나, 저장 키 두 개, 조건 두 개). TipKit 은 시스템 프레임워크라 의존성 규칙에는 걸리지 않지만 쓰지 않는다.
  이유: 데이터 초기화(`Tips.resetDatastore`)가 `Tips.configure` 전에만 되어 "다시 보기"가 즉시 반영되지 않고,
  필름 바가 시스템 액세서리 안이라 팝오버를 붙일 수 있는지 확인되지 않았다. 이 두 가지는 문서 기억 기준이며 실행으로 확인하지 않았다.
- 격리: 새 actor 나 서비스는 없다. 시작 카드의 버튼이 메인 액터에서 `Task` 하나를 만들어
  `await camera.start()` → `await weather.refresh()` → `hasStarted = true` 를 차례로 부른다. 권한 응답을 끝까지 기다려야 하므로 뷰 수명에 묶지 않는다.
  중복 탭은 `@State isStarting` 으로 막는다.
- `LiveCameraFeed.start` 는 다시 불러도 안전하다(권한·구성·실행 여부를 매번 확인, `LiveCameraFeed.swift:28-45`).
  그래서 카드가 먼저 `start()` 를 부르고 뒤이어 `CameraScreen` 의 `.task` 가 다시 불러도 된다. `MockCameraFeed.start` 도 같은지는 구현 때 확인한다.

---

## 5. 필름 확장안

### 5.1 구성: 날씨 계열 3개 × 4종 = 12종

계열을 날씨로 나눈다. 앱의 정체성과 같고, 추천이 "오늘 날씨의 계열"로 자연스럽게 이어지며, 계열마다 흑백을 하나씩 넣어
지금은 추천되지 않는 흑백(`Weather.swift:178-184`)도 눈에 띄게 된다. 계열당 4종이면 지금의 2열 타일 격자를 그대로 쓸 수 있다.

필터 순서는 `matrix → (할레이션) → (블룸) → colorControls → (하이라이트) → grain → vignette` 이다. 표의 값은 기존 헬퍼의 인자다.
`matrix(r, g, b, bias)`, `cc(채도, 대비, 밝기)`, `grain(양, 크기)`.

**맑은 날** (`daylight`)

| rawValue | 이름 | 한 줄 설명 | 레시피 |
|---|---|---|---|
| `warmDaylight` | Warm Daylight | 따뜻한 색온도와 부드러운 하이라이트 | 기존 그대로 |
| `goldenHour` | Golden Hour | 노을빛 앰버와 짙은 주변부 | matrix(1.16, 0.98, 0.72, bias 0.04/0.01/0) · cc(1.22, 1.06) · 하이라이트 0.8 · grain(0.12, 1.0) · vignette 0.9 |
| `summerFade` | Summer Fade | 햇빛에 바랜 여름 사진, 옅은 색과 들린 블랙 | matrix(0.98, 1.02, 0.94, bias 0.07/0.075/0.06) · cc(0.82, 0.84, 0.02) · grain(0.10, 1.0) · vignette 0.3 |
| `monoTriX` | Mono Tri-X | 높은 콘트라스트의 흑백, 굵은 그레인 | 기존 그대로 |

**흐리고 젖은 날** (`overcast`)

| rawValue | 이름 | 한 줄 설명 | 레시피 |
|---|---|---|---|
| `rainyCool` | Rainy Cool | 차가운 색온도, 낮은 채도, 들린 블랙 | 기존 그대로 |
| `cloudyMatte` | Cloudy Matte | 흐린 날의 중성 톤, 부드러운 매트 | matrix(1.0, 0.99, 0.96, bias 0.05/0.048/0.045) · cc(0.78, 0.9) · grain(0.14, 1.1) · vignette 0.5 |
| `snowBlue` | Snow Blue | 밝고 푸른 그림자, 고운 입자 | matrix(0.92, 1.0, 1.1, bias 0.02/0.04/0.08) · cc(0.86, 0.96, 0.05) · 하이라이트 0.85 · grain(0.08, 1.0) · vignette 0.3 |
| `monoSoft` | Mono Soft | 낮은 대비의 흑백, 안개 같은 회색 | cc(0, 0.92, 0.02) 다음에 matrix(1, 1, 1, bias 0.04/0.04/0.045) · grain(0.16, 1.0) · vignette 0.5 |

**밤** (`night`)

| rawValue | 이름 | 한 줄 설명 | 레시피 |
|---|---|---|---|
| `nightCine` | Night Cine 800 | 청록 그림자와 붉은 번짐, 강한 그레인 | 기존 그대로 |
| `neonTeal` | Neon Teal | 청록 그림자와 분홍 네온, 번지는 불빛 | matrix(1.08, 0.92, 1.06, bias -0.02/0.045/0.07) · 블룸(반경 10, 세기 0.5) · cc(1.25, 1.12) · grain(0.22, 1.5) · vignette 0.9 |
| `sodiumLamp` | Sodium Lamp | 주황 가로등 아래의 밤, 깊은 주변부 | matrix(1.12, 1.0, 0.70, bias 0.02/0.015/-0.02) · cc(0.9, 1.15, -0.03) · grain(0.22, 1.4) · vignette 1.1 |
| `monoNight` | Mono Night | 거친 입자와 깊은 블랙의 밤 흑백 | cc(0, 1.5, -0.05) · grain(0.38, 2.2) · vignette 1.2 |

이름과 구성은 내 판단이다(사용자 확인 필요). 기존 4종의 이름은 바꾸지 않았다.

**레시피 검증 범위.** 위 값으로 기존 헬퍼와 같은 Core Image 연산을 맥에서 돌려 견본 시트(견본 장면, Mock 밤·비·공원 장면)를 만들어 눈으로 확인했다.
12종이 작은 타일 크기에서도 서로 구분된다. 다만 장면이 일러스트이고 실사진과 실기기에서는 보지 않았으므로 **이 값은 출발점**이다.
가장 가까운 쌍은 낮 장면의 Golden Hour ↔ Sodium Lamp, 밤 장면의 Mono Tri-X ↔ Mono Night 이다. 실사진으로 조정할 때 이 두 쌍을 먼저 본다.

**실시간 비용.** 라이브 프리뷰는 매 프레임 같은 `apply` 를 돈다(`FilmPreviewView.swift:25`, 30fps). 블러 계열 필터는 비싸다.
12종 중 블러를 쓰는 것은 Night Cine 800(할레이션 + 블룸)과 Neon Teal(블룸) 둘뿐이게 했다. 새 필름에 블러를 더 넣지 않는다.

**렌더러 변경 방식.** `apply` 의 `switch` 에 case 8개를 더한다. **기존 4개 case 의 본문은 건드리지 않는다**(옛 필름의 색이 바뀌지 않게 하는 가장 싼 방법이다).
헬퍼 추출은 꼭 필요하지 않다. 하이라이트 조정이 세 곳, 블룸이 두 곳에서 쓰이므로 한 줄짜리 헬퍼 둘(`highlights`, `bloom`)을 뽑는 정도는 괜찮고,
할레이션은 쓰는 곳이 하나라 그대로 둔다. 레시피를 값 타입 표로 바꾸는 안은 지금 규모에서는 과하다.

### 5.2 2차 후보 계열

"실험실" 계열(레드스케일, 크로스 프로세스, 세피아 등 4종)이 다음 후보다. `FilmFamily` 에 case 하나와 필름 4종을 더하면 시트와 랩에 섹션 하나가 생긴다.
날씨와 무관한 계열이므로 추천에는 넣지 않는다.

### 5.3 날씨 · 무드와 추천

무드마다 계열 하나와 주 추천 하나를 둔다. 배열이나 순위는 두지 않는다.

| 무드 | 계열 | 주 추천 | 지금과 다른가 |
|---|---|---|---|
| clear | 맑은 날 | Warm Daylight | 같음 |
| sunset | 맑은 날 | Golden Hour | 바뀜(지금은 Warm Daylight) |
| rain | 흐리고 젖은 날 | Rainy Cool | 같음 |
| cloudy | 흐리고 젖은 날 | Cloudy Matte | 바뀜(지금은 Rainy Cool) |
| snow | 흐리고 젖은 날 | Snow Blue | 바뀜(지금은 Rainy Cool) |
| night | 밤 | Night Cine 800 | 같음 |

- 추천에 쓰는 무드는 `weather.snapshot?.mood` 이고, 날씨를 못 읽으면(denied·failed) `moodTag.mood` 다. 읽는 중에는 추천하지 않는다.
  필름 랩이 이미 같은 식을 쓴다(`FilmLabScreen.swift:20-22`). 지금 카메라와 시트는 날씨가 있을 때만 추천한다.
- sunset 은 무드 태그로만 나오므로(0장) Golden Hour 가 주 추천이 되는 경우는 드물다. 그래도 맑은 날이면 맑은 날 계열이 시트 맨 위에 오므로 바로 보인다.
  일몰 시각으로 sunset 을 판정하는 것은 2차 후보다.

### 5.4 12종에서도 쓸 수 있는 선택 UI

**필름 시트**(`FilmSwapSheet`, 높이는 지금처럼 중간·전체)

```
필름 교체                                  [닫기]
┌ 오늘의 필름 ────────────────────────┐
│ (☀) 창천동 12°C 맑음        방금 전     │
│ ──────────────────────────────── │
│ (◐) 맑은 날엔 Warm Daylight    [장착됨] │
└────────────────────────────────┘
맑은 날 · 오늘
[ 견본 + 이름 ] [ 견본 + 이름 ]
[ 견본 + 이름 ] [ 견본 + 이름 ]
흐리고 젖은 날
[ ... ] [ ... ]
[ ... ] [ ... ]
밤
[ ... ] [ ... ]
[ ... ] [ ... ]
```

- 맨 위 카드는 지금의 날씨 요약과 제안 행 그대로다(`FilmSwapSheet.swift:88-144`).
- 계열 섹션 3개. **오늘 날씨의 계열이 맨 위**에 오고 머리글에 "오늘"이 붙는다. 타일은 지금의 `presetTile` 을 그대로 쓴다.
- 타일을 누르면 바로 장착되고 시트는 닫히지 않는다(지금과 같음). 시트를 연 채 뷰파인더로 결과를 본다.
- 열 때 장착한 필름이 오늘 계열에 없으면 그 타일로 스크롤한다. 지금의 "셋째 타일부터 스크롤" 로직(`FilmSwapSheet.swift:69-73`)을 이것으로 바꾼다.
- "최근 컷" 섹션은 없앤다(3.3).
- 견본은 `PresetSampleView` 가 한 번 만든 이미지를 메인 액터의 캐시에 담아 다시 쓴다(360×480 12장, 약 8MB).

**필름 랩**(`FilmLabScreen`): 계열 머리글 3개 아래에 지금의 행(`presetRow`: 견본, 이름, 설명, 장착)을 12개 둔다. 기본값 카드는 없앤다.

### 5.5 기존 `Shot` · `@AppStorage` 호환

결론: **마이그레이션이 필요 없다. 단, 기존 rawValue 4개는 절대 바꾸거나 지우지 않는다.**

- `Shot.preset` 은 `FilmPreset`(String rawValue, Codable)으로 저장된다. `ModelContainer(for: Shot.self)` 만 쓰고 버전 스키마가 없다(`TempFilmApp.swift:37-40`).
- 실험으로 확인했다(맥 SwiftData, macOS 27.2.1, Swift 6.4.2. iOS 26 시뮬레이터에서는 돌리지 않았다).
  - case 2개짜리 enum 으로 만든 저장소를 case 를 더한 빌드로 열면 옛 레코드가 그대로 읽히고 새 case 도 저장된다.
  - 반대로 저장소에 enum 에 없는 rawValue 가 있으면 fetch 가 **오류를 던지는 것이 아니라 프로세스가 죽는다**
    (`Fatal error: Failed to decode a composite attribute … Cannot initialize Preset from invalid String value goldenHour`).
- 따라서
  1. 기존 4개 rawValue(`warmDaylight`, `rainyCool`, `nightCine`, `monoTriX`)를 고정한다. 표시 이름(`name`)은 바꿔도 된다. 6.2 의 테스트로 막는다.
  2. 새 필름으로 찍은 뒤 옛 빌드를 같은 기기에 깔면 현상소에서 죽는다. 개발 중 브랜치를 오갈 때는 시뮬레이터에서 앱을 지운다.
     배포 후에는 내려 깔 일이 없어 실사용 위험은 낮다.
  3. 나중에 필름을 없애고 싶으면 case 를 지우지 말고 목록에서만 숨긴다.
- `@AppStorage(StorageKey.preset)` 은 모르는 rawValue 를 만나면 기본값(`warmDaylight`)으로 돌아간다. 죽지 않는다(프레임워크 동작 기준, 실행 확인 안 함).
- 저장된 JPEG 는 필터가 구워져 있어 옛 컷의 모습은 변하지 않는다.
- 추천이 바뀌는 무드(cloudy, snow, sunset)는 저장된 값이 아니라 계산값이라 호환 문제가 없다.

### 5.6 다른 축을 늘릴 가치가 있는가 — 내 판단(사용자 확인 필요)

| 축 | 늘리는 비용 | 판단 |
|---|---|---|
| 프레임(지금 3종) | 종류 하나마다 `framed`·`photoRect`·`export` 의 그리기 코드, 프레임별 테스트, 컷 상세의 전환 UI | 1차에서 늘리지 않는다. 찍은 뒤에도 바꿀 수 있어 "해 보는 재미"가 이미 컷 상세에 있다 |
| 비율(지금 3:4, 4:5) | `AspectRatio` case 하나. 다만 프레임·내보내기 배치가 정사각에서 맞는지 확인이 필요하다 | 1차에서 늘리지 않는다. 1:1 은 폴라로이드와 어울리므로 2차 후보 |
| 각인 스타일(색·서체) | `CutInfo`, 프레임 그리기, 내보내기 전부 | 하지 않는다. 기온 색 각인이 이미 정체성이다 |

1차에서 늘리는 축은 필름 하나다. 축을 둘 이상 늘리면 조합을 고르는 UI 가 다시 카메라로 올라온다.

---

## 6. 데이터 · 타입 변경, 테스트, 실행 인자

### 6.1 파일별 변경

경로는 `TempFilm/Sources/` 기준이다.

**Models**

- `Models/FilmOptions.swift`
  - `StorageKey` 에 `static let hasStarted = "hasStarted"`, `static let coachStep = "coachStep"` 추가.
  - 새 타입:
    ```swift
    enum FilmFamily: String, CaseIterable, Identifiable, Sendable {
        case daylight, overcast, night
        var id: Self { self }
        var label: String        // "맑은 날" / "흐리고 젖은 날" / "밤"
        var presets: [FilmPreset] // FilmPreset.allCases 에서 family 가 같은 것
    }
    ```
  - `FilmPreset` 에 case 8개(`goldenHour`, `summerFade`, `cloudyMatte`, `snowBlue`, `monoSoft`, `neonTeal`, `sodiumLamp`, `monoNight`)와
    `var family: FilmFamily` 추가. `name`·`summary`·`swatch` 에 새 case 채우기. 신규 스와치 두 색은 시안에서 받는다.
    선언 순서는 계열 순서(5.1 의 표)로 둔다. rawValue 는 이름이라 순서를 바꿔도 저장에 영향이 없다.
- `Models/Weather.swift`
  - `WeatherMood` 에 `var family: FilmFamily` 추가, `suggestedPreset` 을 5.3 표대로 수정.
  - `func recommendation(excluding current: FilmPreset) -> FilmPreset?` 추가(`suggestedPreset == current ? nil : suggestedPreset`).
  - `chipPreset(current:dismissed:)` 는 마지막 정리 단위에서 지운다(카메라 화면이 아직 쓰고 있어 먼저 지우면 빌드가 깨진다).
- `Models/Shot.swift`, `Models/CutInfo.swift`: 변경 없음.

**Services**

- `Services/FilmRenderer.swift`: `apply` 에 case 8개. 기존 4개 case 본문은 그대로. 선택으로 `highlights`·`bloom` 헬퍼.
- `Services/MockWeatherSource.swift`: `var mood: WeatherMood = .clear` 를 받아 조건·기온·낮밤을 바꾼다
  (clear 12°C 맑음 낮 / rain 9°C 비 / cloudy 7°C 흐림 / snow -2°C 눈 / night 4°C 맑음 밤). `#if DEBUG` 유지.
- `CameraEngine`, `LiveCameraFeed`, `LocationWeatherService`, `FilmPreviewView`: 변경 없음.

**App**

- `App/DebugLaunch.swift`: `-weatherMood` 읽기(6.3).
- `App/TempFilmApp.swift`: `MockWeatherSource` 에 무드 전달.
- `App/RootView.swift`
  - `@AppStorage(StorageKey.hasStarted)`, `@AppStorage(StorageKey.coachStep)` 추가.
  - `hasStarted == false` 이면 `WelcomeCard` 를 오버레이로 띄우고, `prepare()` 와 `scenePhase` 의 `weather.refresh()` 를 건너뛴다
    (`RootView.swift:69-72, 86`). 이 가드가 없으면 카드보다 위치 알림이 먼저 뜬다.
  - 카드의 시작 동작: `await camera.start()` → `await weather.refresh()` → `hasStarted = true`.
  - 필름 시트를 열 때 `coachStep == .film` 이면 `.done` 으로 바꾼다.

**Views**

- `Views/Camera/CameraScreen.swift`: 툴바·`viewfinderControls`·`suggestionChip`·`dismissedMoods` 삭제, 내비게이션 바 숨김,
  프레임 버튼을 촬영 옵션 `Menu` 로 교체, 각인 줄을 `StampLine` 으로 교체, 뷰파인더 아래쪽에 말풍선 자리,
  `.task(id: hasStarted)` 로 바꿔 `hasStarted` 일 때만 `camera.start()`.
- `Views/Camera/StampLine.swift`(신규): 지금의 `stampPreview` 와 `RecordingLED`, 날씨 배지의 무드 메뉴를 묶는다.
  `struct StampLine: View { let info: CutInfo }` — 날씨 상태는 환경의 `LocationWeatherService` 에서 읽는다.
- `Views/Camera/WelcomeCard.swift`(신규): `struct WelcomeCard: View { let onStart: () async -> Void }`.
- `Views/Common/CoachBubble.swift`(신규):
  ```swift
  enum CoachStep: String { case stamp, film, done }
  struct CoachBubble: View { let text: String; let onDismiss: () -> Void }
  ```
- `Views/Camera/FilmDial.swift`, `Views/Camera/WeatherBadge.swift`: 삭제.
- `Views/Common/BottomAccessory.swift`: 날씨 문구 삭제, 3.5 의 문구, 스와치 아이콘.
- `Views/Common/CutView.swift`: `PresetSampleView` 에 견본 캐시. 격리를 추론에 맡기지 않도록
  `@MainActor private enum SampleCache { static var images: [FilmPreset: CGImage] = [:] }` 형태로 둔다.
- `Views/Sheets/FilmSwapSheet.swift`: 계열 섹션, 최근 컷 삭제, 스크롤 로직 교체, 추천 무드 식 변경(5.3).
- `Views/Sheets/SettingsSheet.swift`: "안내 다시 보기" 행.
- `Views/Lab/FilmLabScreen.swift`: 계열 섹션, 기본값 카드 삭제. `GlassSegmentedPicker` 는 컷 상세가 쓰므로(`CutDetailScreen.swift:41`) 남긴다.
- `Views/Camera/ResultPreview.swift`, `Views/Darkroom/*`: 변경 없음. 앨범 가져오기는 같은 `@AppStorage` 값을 그대로 쓴다.

### 6.2 테스트 계획

`cd TempFilm && make test` (Swift Testing, 시뮬레이터 `TempFilm iPhone 17`).

| 파일 | 테스트 | 막는 것 |
|---|---|---|
| `Tests/FilmCatalogTests.swift`(신규) | 기존 rawValue 4개가 그대로 해석된다 | 5.5 의 충돌(현상소에서 앱이 죽음) |
| 〃 | 전체 rawValue 12개가 정해진 목록과 같다 | 실수로 이름을 바꾸거나 지우는 것 |
| 〃 | 계열마다 필름이 4종이다, 이름이 서로 다르다, 설명이 비어 있지 않다, 스와치가 두 색이다 | 2열 격자와 문구 누락 |
| 〃 | 모든 `WeatherMood` 의 주 추천이 그 무드의 계열에 속한다 | 추천과 계열 불일치 |
| 〃 | `recommendation(excluding:)` 은 장착 필름이 주 추천이면 nil 이다 | 필름 바 문구 오표시 |
| `Tests/FilmRendererTests.swift` | 모든 필름(`arguments: FilmPreset.allCases`)의 `apply` 결과 범위가 입력과 같다 | 블러·노이즈가 이미지 범위를 넓히는 것 |
| `Tests/StampTests.swift` | `suggestionChip` 테스트를 `recommendation` 테스트로 교체(마지막 정리 단위) | 삭제된 API 참조 |

기존 4종의 색이 유지되는지는 테스트 대신 "기존 case 본문 무변경"을 diff 로 확인한다.
화면 검증은 8.1 의 상태를 SE 와 Pro Max 에서 기본 글자 크기로 캡처한다.

### 6.3 DEBUG 실행 인자

새로 만드는 인자는 하나다.

| 인자 | 동작 |
|---|---|
| `-weatherMood clear\|rain\|cloudy\|snow\|night` | Mock 날씨의 조건·기온·낮밤을 바꾼다. 추천, 계열 순서, 기온 색을 캡처할 때 쓴다 |

나머지는 코드를 더하지 않고 `UserDefaults` 의 실행 인자 영역으로 `@AppStorage` 값을 덮어쓴다.

| 인자 | 용도 |
|---|---|
| `-hasStarted YES -coachStep done` | 시작 카드와 말풍선 없이 시작. **기존 캡처 명령에 모두 붙여야 한다.** 새로 깐 시뮬레이터에서는 시작 카드가 화면을 가린다 |
| `-hasStarted NO` | 시작 카드 캡처 |
| `-hasStarted YES -coachStep stamp` / `film` | 말풍선 ① / ② 캡처(② 는 `-seedSampleShots` 와 함께) |
| `-preset goldenHour` 등 | 필름 12종 캡처 |

주의: 실행 인자로 준 값은 실행 중에 앱이 바꿔도 읽을 때 인자 값이 다시 나온다. 캡처용으로만 쓰고,
첫 실행 흐름 전체는 앱을 지우고 다시 깔거나 설정의 "안내 다시 보기"로 확인한다. 이 동작은 표준 `UserDefaults` 규칙 기준이며 이 저장소에서 돌려 보지는 않았다.

---

## 7. 구현 분할표

같은 파일을 두 단위가 건드리지 않게 나눴다. 같은 파에 있는 단위는 동시에 진행할 수 있다.
구현은 `jeong-ios-dev`, 시안은 `haeun-designer`, 화면 점검은 `soyeon-ui-review`, 문서는 `seyoon-docs-writer`, 리뷰는 `jihoon-reviewer` 가 맡는다.
모든 단위의 공통 완료 기준: `cd TempFilm && make build` 와 `make test` 통과, 한 줄 99자, 4칸 들여쓰기, 숫자 접미사 없는 이름, 커밋·PR 에 AI 작성 흔적 없음.

### 1파 — 선행 조건 없음

| 단위 | 건드리는 파일 | 내용 | 완료 기준 |
|---|---|---|---|
| U1 필름 카탈로그·렌더러 | `Models/FilmOptions.swift`, `Models/Weather.swift`, `Services/FilmRenderer.swift`, `Views/Common/CutView.swift`, `Tests/FilmCatalogTests.swift`(신규), `Tests/FilmRendererTests.swift` | 6.1 의 Models·FilmRenderer·견본 캐시, 6.2 의 신규 테스트. `chipPreset` 은 남긴다 | 기존 4개 case 본문 diff 없음. 지금 화면(다이얼·시트·랩)에 12종이 깨지지 않고 나옴. 신규 스와치는 임시 값으로 두고 U4 전에 시안 값으로 교체 |
| U2 Mock 날씨·실행 인자 | `Services/MockWeatherSource.swift`, `App/DebugLaunch.swift`, `App/TempFilmApp.swift` | `-weatherMood` | 다섯 값으로 실행했을 때 각인 줄과 배경 빛이 바뀜. Mock 은 `#if DEBUG` 안 |
| U3 안내 부품 | `Views/Common/CoachBubble.swift`(신규), `Views/Camera/WelcomeCard.swift`(신규) | 저장 키를 읽지 않는 순수 뷰 둘과 `CoachStep` | `#Preview` 에서 SE 폭으로 문구가 줄 바꿈되어 다 보임 |
| D1 시안 | `design/TempFilm.pen`, `design/screenshots/`, `design/HANDOFF.md` | 8장 브리프 | 8.1 의 화면·상태가 SE 와 Pro Max 로 있음 |

U1 은 case 를 더하기만 하므로 지금 화면이 그대로 빌드된다. 다만 다이얼은 12칩이 되어 보기 나쁘다. 2파가 끝날 때까지 `main` 에 합치지 않거나 한 브랜치에서 이어 간다.

### 2파 — 선행: U1, U3, D1

| 단위 | 건드리는 파일 | 내용 | 완료 기준 |
|---|---|---|---|
| U4 필름 시트 | `Views/Sheets/FilmSwapSheet.swift` | 5.4 | `-showSwapSheet` 와 `-weatherMood` 다섯 값, `-denyWeather` 에서 오늘 계열이 맨 위. SE 에서 12개 이름이 잘리지 않음 |
| U5 필름 랩 | `Views/Lab/FilmLabScreen.swift` | 계열 섹션, 기본값 카드 삭제 | `-tab lab`, `-scrollToBottom` 캡처에서 12행의 이름·설명이 다 보임 |
| U6 카메라 화면 | `Views/Camera/CameraScreen.swift`, `Views/Camera/StampLine.swift`(신규), `Views/Common/BottomAccessory.swift`, `Views/Camera/FilmDial.swift`(삭제), `Views/Camera/WeatherBadge.swift`(삭제) | 3장 전체, 말풍선 자리와 조건(4.2), `hasStarted` 일 때만 카메라 시작 | G1(터치 요소 4개). 날씨 ready·loading·denied 각인 줄. 플래시 켜짐 표시. 필름 바 세 상태. View 가 AVFoundation·CoreLocation 을 직접 부르지 않음 |
| U7 앱 배선·설정 | `App/RootView.swift`, `Views/Sheets/SettingsSheet.swift` | 시작 카드 오버레이와 가드, 시작 순서, 시트 열림 시 단계 변경, "안내 다시 보기" | 앱을 지우고 실행하면 카드 → 카메라 알림 → 위치 알림 순서(실기기). 시뮬레이터에서는 카드 → 카메라 화면. 다시 보기를 누르면 말풍선 ① 이 다시 뜸 |

U6 과 U7 이 나눠 갖는 약속: 키 이름은 U1 의 `StorageKey.hasStarted`·`coachStep` 이다. 말풍선을 보이고 누름·셔터로 넘기는 것은 U6,
시트 열림으로 넘기는 것과 다시 보기는 U7 이다.

### 3파 — 선행: 2파 전부(차례로)

| 단위 | 건드리는 파일 | 내용 | 완료 기준 |
|---|---|---|---|
| U8 정리 | `Models/Weather.swift`, `Tests/StampTests.swift` | `chipPreset` 삭제, 테스트 교체 | `grep chipPreset` 결과 없음, `make test` 통과 |
| V1 화면 점검 | 없음(캡처) | 8.1 전 상태를 SE·Pro Max 로 캡처, 글자 잘림과 가림 확인 | G1–G5 |
| W1 문서 | `CLAUDE.md`, `docs/claude/architecture.md`, `docs/claude/design-system.md`, `design/HANDOFF.md` | 폴더 구조, 실행 인자, 화면 구성 갱신과 부록의 불일치 정리 | 문서와 코드가 같음 |

지금 작업 폴더에 커밋되지 않은 다른 작업이 있다(`CLAUDE.md`, `TempFilm/Project.swift`, `Services/LocationWeatherService.swift`,
`docs/claude/build-and-modules.md`, `Tests/DongNameTests.swift`). U1–U8 은 이 파일들을 건드리지 않는다. W1 의 `CLAUDE.md` 만 겹치므로 그 작업이 커밋된 뒤에 한다.

---

## 8. 시안 브리프(haeun-designer)

### 8.1 필요한 화면과 상태

SE(375×667)와 Pro Max 각각, 기본 글자 크기.

| 화면 | 상태 |
|---|---|
| 카메라 | 기본(날씨 있음) / 날씨 읽는 중 / 날씨 없음(각인 줄이 무드 메뉴) / 플래시 켜짐 / 촬영 옵션 메뉴 열림 / 카메라 권한 없음 |
| 필름 바 | 평소 / 추천이 다른 필름일 때(두 줄) / 현상 중 |
| 시작 카드 | 한 장 |
| 말풍선 | ① 각인 / ② 필름 |
| 필름 시트 | 중간 높이 / 전체 높이, 날씨 있음(추천 미장착·장착됨) / 날씨 없음, 오늘 계열이 맑은 날·흐리고 젖은 날·밤인 경우 |
| 필름 랩 | 12종 계열 목록의 맨 위와 맨 아래 |
| 설정 | "안내 다시 보기" 행 |
| 필름 | 신규 8종의 스와치 두 색과 견본 |

### 8.2 확정된 구조(바꾸지 않는다)

- 뷰파인더 위에는 컨트롤을 두지 않는다. 예외는 말풍선(일시적)과 플래시 상태 표시(표시 전용이면 뷰파인더 위도 가능)뿐이다.
- 카메라 화면에 늘 보이는 터치 요소는 최근 컷, 셔터, 촬영 옵션, 필름 바 넷이다. 카메라 탭에는 내비게이션 바가 없다.
- 촬영 옵션은 시스템 메뉴다. 항목과 순서는 3.2.
- 필름은 필름 바 → 필름 시트에서만 고른다. 시트는 "오늘의 필름" 카드와 계열 3개 × 타일 4개(2열)다.
- 필름 랩은 계열별 목록이고 기본값 카드가 없다.
- 안내는 시작 카드 한 장과 말풍선 둘이다. 페이지 표시, 건너뛰기 버튼, 손가락 애니메이션 같은 튜토리얼 요소는 넣지 않는다.

시안에서 정할 것: 숫자(여백·크기), 옵션 버튼의 플래시 켜짐 표시, 필름 바 왼쪽 아이콘(스와치 제안), 말풍선과 시작 카드의 모양,
시트 중간 높이에서 타일 견본의 높이(지금 92pt. 첫 계열이 얼마나 보일지), 계열 머리글의 "오늘" 표시.

### 8.3 건드리면 안 되는 것

- `DesignTokens.swift` 의 기존 토큰 값과 이름: 색(`ink`, `paper`, `paperInk`, `amber`, `surfaceSheet`, `statusOn`, `textSecondary`, `textTertiary`,
  `glassFill`, `glassFillStrong`, `surfaceCell`, `hairline`, `undeveloped`, `safelight`, `leakCore`, `surfaceCellOnMesh`, `glassTintInk`),
  기온 색 `Color.thermal(_:)`, `Spacing`(4·8·12·16·24), `Radius`(4·12·16·18·20·24), `Motion`, `Font.stamp`.
- 확정된 연출: 기온 색 배경 빛, 셔터 빛샘, 인화 reveal, 결과 화면, 프레임 3종의 모양.
- Liquid Glass 는 콘텐츠 위의 탐색·조작 요소에만 쓴다.
- 글자는 어디서도 잘리지 않는다(말줄임, 화면 밖, 다른 UI 아래 모두 금지). 길면 줄을 바꾸거나 배치를 바꾼다.
- 기존 4종의 이름과 스와치.

### 8.4 신규 토큰 제안

없다. 말풍선과 시작 카드는 기존 색·반경·유리 효과로 만든다. 신규 필름 8종의 스와치는 토큰이 아니라 `FilmPreset.swatch` 의 데이터다.
시안 과정에서 새 토큰이 필요해지면 이 절에 "제안"으로 따로 적고, 기존 토큰을 바꾸지 않는다.

---

## 9. 미결 사항과 위험

### 9.1 사용자 확인이 필요한 것(내 판단으로 정해 둔 것)

| 번호 | 질문 | 내 추천 | 달라지면 바뀌는 범위 |
|---|---|---|---|
| Q1 | '재미'는 룩을 갈아 끼우는 쪽인가, 모으는 쪽인가 | 갈아 끼우기를 1차, 가벼운 수집은 2차 | 수집이면 필름 랩에 사용 기록 표시가 1차로 들어온다 |
| Q2 | 필름 12종의 구성(날씨 계열 3 × 4)과 신규 8종의 이름 | 5.1 | 이름만 바뀌면 U1 의 문자열. rawValue 는 배포 전에 확정해야 한다 |
| Q3 | 카메라 위 필름 다이얼을 없애도 되는가 | 없앤다. 빠른 전환이 아쉬우면 2차에서 뷰파인더 좌우 쓸기로 보완 | 남기면 G1 을 못 지키고 12종을 담을 수 없다 |
| Q4 | 플래시·비율·프레임·설정을 메뉴 하나로 모아도 되는가 | 모은다 | 플래시만 밖에 두면 터치 요소가 5개가 된다 |
| Q5 | 필름 랩의 기본값 카드를 없애도 되는가 | 없앤다(같은 값을 메뉴에서 바꾼다) | 남기면 U5 가 작아지고 중복이 남는다 |
| Q6 | 프레임·비율은 1차에서 늘리지 않는다 | 5.6 | 늘리면 렌더러·테스트·컷 상세까지 번진다 |
| Q7 | 시작 카드 문구와 권한 순서(카메라 → 위치) | 4.1 | 문구만 바뀐다 |

### 9.2 위험

| 위험 | 정도 | 대응 |
|---|---|---|
| 필름을 바꾸는 데 탭이 한 번 더 든다 | 중 | 시트를 연 채 뷰파인더가 바뀌는 것이 보이는지 SE 중간 높이에서 먼저 확인한다. 안 보이면 시트 높이를 낮추는 것을 시안에서 검토 |
| 플래시가 메뉴 안이라 급할 때 느리다 | 하 | 켜짐 표시로 사고만 막는다. 불편하다는 반응이 있으면 플래시만 밖으로 |
| 설정이 메뉴 안이라 찾기 어렵다 | 하 | 권한 문제는 각 화면의 "설정 열기"가 따로 있다 |
| 레시피를 일러스트 장면으로만 봤다. 실사진의 피부색, 실기기 프리뷰 프레임 속도는 모른다 | 중 | U1 뒤 실기기에서 12종을 돌려 보고 값을 조정한다. 블러 필름은 2종으로 묶어 두었다 |
| 저장소에 모르는 rawValue 가 있으면 앱이 죽는다(5.5) | 중 | rawValue 고정 테스트. 개발 중 브랜치 전환 때 앱 삭제. TestFlight 에서 옛 빌드를 다시 깔지 않는다. iOS 시뮬레이터에서의 재현은 하지 않았다 |
| 필름 바의 두 줄 문구가 시스템 액세서리 높이와 축소 배치에서 맞는지 모른다 | 중 | 지금도 좁으면 두 줄을 쓰고 있다(`BottomAccessory.swift:61-72`). U6 에서 SE 캡처로 확인하고, 안 맞으면 추천 문구를 시트 안에만 둔다 |
| 견본 12장 캐시(약 8MB) | 하 | 메모리 경고에서 비우는 것은 필요해지면 넣는다 |
| 다른 미커밋 작업과 겹친다 | 하 | 7장 끝의 주의 |
| `WeatherMood.sunset` 이 실제 날씨로는 나오지 않아 Golden Hour 가 주 추천이 되는 일이 드물다 | 하 | 맑은 날 계열에 들어 있어 맑은 날이면 보인다. 일몰 판정은 2차 |

### 9.3 2차 후보(이번에 하지 않는다)

뷰파인더 좌우 쓸기로 필름 전환, 필름 랩의 사용 기록(필름별 컷 수, 안 써 본 필름), 실험실 계열 4종, 1:1 비율, 일몰 시각 판정,
결과 화면에서 프레임 바꾸기, 추천 필름의 날짜별 순환.

---

## 부록. 문서와 코드가 다른 곳

설계는 코드를 기준으로 했다. W1 에서 같이 고친다.

- `CLAUDE.md` 폴더 구조: Tests 목록에 `ThermalRampTests` 가 없고, `Views/Common` 목록에 `EquipCapsule`·`FilmLight` 가 없다.
- `docs/claude/design-system.md` 토큰 표: `undeveloped`, `safelight`, `leakCore`, `surfaceCellOnMesh`, `glassTintInk`, `Motion`, `Color.thermal(_:)` 가 없다.
- 코드 주석이 가리키는 "§6 S1-b", "§7"(빛샘 암실 명세, 예: `CameraScreen.swift:334`)에 해당하는 문서가 `docs/superpowers/specs/` 에 없다.
- `FilmOptions.swift` 의 주석 "필름 프리셋 4종", "다이얼 스와치"는 U1 에서 고친다.
