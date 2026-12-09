//
//  DongNameTests.swift
//  TempFilm
//
//  Created by euijjang97 on 12/9/26.
//

import Testing
@testable import TempFilm

@Suite("동 이름 추출")
struct DongNameTests {
    @Test(
        "실측 shortAddress 에서 동을 뽑는다",
        arguments: [
            ("서울특별시 마포구 동교동 148-12", "동교동"),
            ("서귀포시 서홍동 289-8", "서홍동"),
            ("수원시 팔달구 인계동 1111", "인계동"),
            ("서울특별시 성동구 성수동2가 315-63", "성수동2가"),
            ("해운대구 중1동", "중1동"),
        ]
    )
    func extractsDong(address: String, expected: String) {
        #expect(LiveWeatherSource.dongName(in: [address]) == expected)
    }

    @Test(
        "도로명·영문 주소에는 동이 없다",
        arguments: [
            "서울특별시 서초구 서초대로",
            "부산광역시 해운대구 해운대해변로 264",
            "1 Infinite Loop, 쿠퍼티노",
            "",
        ]
    )
    func noDong(address: String) {
        #expect(LiveWeatherSource.dongName(in: [address]) == nil)
    }

    @Test(
        "구 이름을 뽑고, 구가 없거나 영문이면 nil 이다",
        arguments: [
            ("서울특별시 서초구 서초대로", "서초구"),
            ("부산광역시 해운대구 해운대해변로 264", "해운대구"),
            ("서귀포시 서홍동 289-8", nil),
            ("1 Infinite Loop, 쿠퍼티노", nil),
            ("Seocho-daero, Seocho-gu, Seoul", nil),
            ("", nil),
        ] as [(String, String?)]
    )
    func extractsGu(address: String, expected: String?) {
        #expect(LiveWeatherSource.guName(in: [address]) == expected)
    }
}
