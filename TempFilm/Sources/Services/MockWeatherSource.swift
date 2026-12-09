//
//  MockWeatherSource.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

#if DEBUG
import Foundation

/// 시뮬레이터용 가짜 날씨. `-denyWeather YES` 로 위치 거부, `-weatherMood` 로 날씨를 바꾼다.
struct MockWeatherSource: WeatherSource {
    var isDenied = false
    var mood: WeatherMood = .clear

    func current() async throws -> WeatherSnapshot {
        if isDenied { throw WeatherError.denied }
        let sky: (temperatureC: Double, condition: SkyCondition, isDay: Bool) = switch mood {
        case .clear, .sunset: (12, .clear, true)
        case .rain: (9, .rain, true)
        case .cloudy: (7, .cloudy, true)
        case .snow: (-2, .snow, true)
        case .night: (4, .clear, false)
        }
        return WeatherSnapshot(
            neighborhood: "창천동", temperatureC: sky.temperatureC, condition: sky.condition,
            isDay: sky.isDay, updatedAt: .now, source: .mock
        )
    }
}
#endif
