//
//  MockWeatherSource.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

#if DEBUG
import Foundation

/// 시뮬레이터용 가짜 날씨. `-denyWeather YES` 로 위치 거부 상태를 본다.
struct MockWeatherSource: WeatherSource {
    var isDenied = false

    func current() async throws -> WeatherSnapshot {
        if isDenied { throw WeatherError.denied }
        return WeatherSnapshot(
            neighborhood: "창천동", temperatureC: 12, condition: .clear, isDay: true,
            updatedAt: .now, source: .mock
        )
    }
}
#endif
