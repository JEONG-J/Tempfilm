# PR 리뷰 규칙

> 핵심 요약은 `CLAUDE.md` 참고.

- 작성자: 제옹(euijjang97)

## 리뷰 작성 형식

**지적 사항이 있는 파일만** 아래 형식으로 작성한다.

```
## PR #{번호} — {제목} ({작성자})

### {파일 경로}
* {파일 설명 한 줄}

> {지적 사항 / 개선 제안}
```

## 체크리스트

- [ ] ViewModel·`ObservableObject` 를 새로 만들지 않았는가
- [ ] View 가 AVFoundation·CoreLocation·WeatherKit·Core Image 를 직접 쓰지 않는가
- [ ] Mock 데이터가 `#if DEBUG` 로 감싸져 있는가
- [ ] 시뮬레이터에서 Mock 으로 동작하는가
- [ ] 권한 거부·날씨 실패 상태를 처리했는가
- [ ] 글자가 잘리거나 가려지는 곳이 없는가
- [ ] 식별자에 의미 없는 숫자 접미사·비표준 약어가 없는가
- [ ] 테스트는 Swift Testing(`@Suite`/`@Test`/`#expect`)이고 파일명이 `{대상}Tests.swift` 인가
