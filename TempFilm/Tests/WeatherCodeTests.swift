//
//  WeatherCodeTests.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import Foundation
import Testing
@testable import TempFilm

@Suite("날씨 코드")
struct WeatherCodeTests {
    @Test(
        "WMO weather code 를 여섯 가지 날씨로 줄인다",
        arguments: [
            (0, SkyCondition.clear), (1, .clear), (2, .cloudy), (3, .cloudy),
            (45, .fog), (48, .fog), (51, .rain), (65, .rain), (81, .rain),
            (71, .snow), (77, .snow), (86, .snow), (95, .thunder), (99, .thunder),
        ]
    )
    func mapping(code: Int, expected: SkyCondition) {
        #expect(SkyCondition(weatherCode: code) == expected)
    }

    @Test("Open-Meteo current 응답을 읽는다")
    func openMeteoDecoding() throws {
        let json = Data("""
        {"latitude":37.56,"longitude":126.94,
         "current":{"time":"2026-12-07T15:15","interval":900,
                    "temperature_2m":12.3,"weather_code":61,"is_day":0}}
        """.utf8)

        let reading = try OpenMeteo.decode(json)

        #expect(reading.temperature == 12.3)
        #expect(reading.condition == .rain)
        #expect(reading.isDay == false)
    }

    @Test("Open-Meteo 요청 좌표는 소수 둘째 자리로 줄인다")
    func openMeteoURL() {
        let url = OpenMeteo.url(latitude: 37.556_789, longitude: 126.936_123)

        #expect(url.absoluteString.contains("latitude=37.56&longitude=126.94"))
        #expect(url.absoluteString.contains("current=temperature_2m,weather_code,is_day"))
    }
}
