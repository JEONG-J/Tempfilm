//
//  Weather.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 각인에 쓰는 날씨 상태. WeatherKit·Open-Meteo 값을 이 여섯 가지로 줄인다.
enum SkyCondition: String, CaseIterable, Codable, Sendable {
    case clear
    case cloudy
    case fog
    case rain
    case snow
    case thunder

    var label: String {
        switch self {
        case .clear: "맑음"
        case .cloudy: "흐림"
        case .fog: "안개"
        case .rain: "비"
        case .snow: "눈"
        case .thunder: "뇌우"
        }
    }

    var symbol: String {
        switch self {
        case .clear: "sun.max"
        case .cloudy: "cloud"
        case .fog: "cloud.fog"
        case .rain: "cloud.rain"
        case .snow: "snowflake"
        case .thunder: "cloud.bolt.rain"
        }
    }

    var mood: WeatherMood {
        switch self {
        case .clear: .clear
        case .cloudy, .fog: .cloudy
        case .rain, .thunder: .rain
        case .snow: .snow
        }
    }

    /// WMO weather code(Open-Meteo `weather_code`) 매핑
    init(weatherCode: Int) {
        switch weatherCode {
        case 0, 1: self = .clear
        case 45, 48: self = .fog
        case 51...67, 80...82: self = .rain
        case 71...77, 85, 86: self = .snow
        case 95...99: self = .thunder
        default: self = .cloudy
        }
    }
}

/// 현재 위치의 날씨 한 번 읽은 값
struct WeatherSnapshot: Equatable, Sendable {
    enum Source: Sendable {
        case weatherKit
        case openMeteo
        case mock
    }

    var neighborhood: String?
    var temperatureC: Double
    var condition: SkyCondition
    var isDay: Bool
    var updatedAt: Date
    var source: Source

    var mood: WeatherMood { isDay ? condition.mood : .night }
    var symbol: String { isDay || condition != .clear ? condition.symbol : "moon.stars" }

    /// "창천동 12°C 맑음"
    var summary: String {
        let reading = "\(CutInfo.temperatureText(temperatureC)) \(condition.label)"
        return neighborhood.map { "\($0) \(reading)" } ?? reading
    }
}

/// 위치·날씨를 못 쓸 때 사용자가 고르는 각인 무드
enum MoodTag: String, CaseIterable, Identifiable, Codable, Sendable {
    case sunny
    case rainy
    case sunset
    case nightWalk
    case cloudy
    case snowy

    var id: Self { self }

    var label: String {
        switch self {
        case .sunny: "맑은 날"
        case .rainy: "비 오는 날"
        case .sunset: "노을"
        case .nightWalk: "밤 산책"
        case .cloudy: "흐림"
        case .snowy: "눈"
        }
    }

    var symbol: String {
        switch self {
        case .sunny: "sun.max"
        case .rainy: "cloud.rain"
        case .sunset: "sun.horizon"
        case .nightWalk: "moon"
        case .cloudy: "cloud"
        case .snowy: "snowflake"
        }
    }

    var mood: WeatherMood {
        switch self {
        case .sunny: .clear
        case .rainy: .rain
        case .sunset: .sunset
        case .nightWalk: .night
        case .cloudy: .cloudy
        case .snowy: .snow
        }
    }
}

/// 현상소·필름 랩 배경 MeshGradient 무드(3×3, 행 우선 9색)
enum WeatherMood: CaseIterable, Sendable {
    case clear
    case rain
    case sunset
    case night
    case cloudy
    case snow

    var colors: [Color] {
        let hexes: [UInt32] = switch self {
        case .clear: [0x3A6EA5, 0x6E9BC9, 0xF2A776, 0x2C4F7C, 0xB98AA0, 0xE58F65,
                      0x18263F, 0x3B3550, 0x7A4A44]
        case .rain: [0x4A5A70, 0x5F7088, 0x3A4A66, 0x2E3B52, 0x44536B, 0x26324A,
                     0x151C2B, 0x1E2738, 0x121826]
        case .sunset: [0xFF8A4C, 0xE0626B, 0x9B3F75, 0xC8553D, 0x8E3B6E, 0x4B2A5E,
                       0x3A1E3F, 0x2A1736, 0x170F22]
        case .night: [0x1C2541, 0x2E2A5C, 0x4B2E6E, 0x121A33, 0x1F1D45, 0x2D1F4F,
                      0x0A0E1E, 0x0E0F24, 0x140E26]
        case .cloudy: [0x6B7C8F, 0x7F8E9E, 0x5D6D80, 0x4A5868, 0x5B6878, 0x435161,
                       0x2A333E, 0x323C48, 0x262E38]
        case .snow: [0x93AECB, 0xB5C8DD, 0x8AA5C4, 0x7F98B6, 0x9AB0C9, 0x7189A8,
                     0x3E5270, 0x4D6280, 0x33465F]
        }
        return hexes.map { Color(hex: $0) }
    }

    /// "맑은 날엔 Warm Daylight" 의 앞부분
    var suggestionLead: String {
        switch self {
        case .clear: "맑은 날엔"
        case .rain: "비 오는 날엔"
        case .sunset: "노을엔"
        case .night: "밤엔"
        case .cloudy: "흐린 날엔"
        case .snow: "눈 오는 날엔"
        }
    }

    /// 이 무드의 필름 계열
    var family: FilmFamily {
        switch self {
        case .clear, .sunset: .daylight
        case .rain, .cloudy, .snow: .overcast
        case .night: .night
        }
    }

    /// 이 무드에 권하는 필름
    var suggestedPreset: FilmPreset {
        switch self {
        case .clear: .warmDaylight
        case .sunset: .goldenHour
        case .rain: .rainyCool
        case .cloudy: .cloudyMatte
        case .snow: .snowBlue
        case .night: .nightCine
        }
    }

    /// 지금 필름과 다를 때만 권하는 필름
    func recommendation(excluding current: FilmPreset) -> FilmPreset? {
        suggestedPreset == current ? nil : suggestedPreset
    }
}
