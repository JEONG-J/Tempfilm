//
//  FilmOptions.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// `@AppStorage` 키. 여러 화면이 같은 값을 읽고 쓴다.
enum StorageKey {
    static let preset = "preset"
    static let frame = "frame"
    static let ratio = "ratio"
    static let moodTag = "moodTag"
    static let autoSave = "autoSave"
    static let stampsNeighborhood = "stampsNeighborhood"
    static let hasStarted = "hasStarted"
    static let coachStep = "coachStep"
}

/// 필름 계열. 날씨로 나눈다.
enum FilmFamily: String, CaseIterable, Identifiable, Sendable {
    case daylight
    case overcast
    case night

    var id: Self { self }

    var label: String {
        switch self {
        case .daylight: "맑은 날"
        case .overcast: "흐리고 젖은 날"
        case .night: "밤"
        }
    }

    var presets: [FilmPreset] { FilmPreset.allCases.filter { $0.family == self } }
}

/// 필름 프리셋 12종(계열 3 × 4). 필터 값은 `FilmRenderer.apply(_:to:)` 에 있다.
/// 기존 rawValue 는 `Shot` 저장에 쓰이므로 바꾸거나 지우지 않는다.
enum FilmPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case warmDaylight
    case goldenHour
    case summerFade
    case monoTriX
    case rainyCool
    case cloudyMatte
    case snowBlue
    case monoSoft
    case nightCine
    case neonTeal
    case sodiumLamp
    case monoNight

    var id: Self { self }

    var family: FilmFamily {
        switch self {
        case .warmDaylight, .goldenHour, .summerFade, .monoTriX: .daylight
        case .rainyCool, .cloudyMatte, .snowBlue, .monoSoft: .overcast
        case .nightCine, .neonTeal, .sodiumLamp, .monoNight: .night
        }
    }

    var name: String {
        switch self {
        case .warmDaylight: "Warm Daylight"
        case .goldenHour: "Golden Hour"
        case .summerFade: "Summer Fade"
        case .monoTriX: "Mono Tri-X"
        case .rainyCool: "Rainy Cool"
        case .cloudyMatte: "Cloudy Matte"
        case .snowBlue: "Snow Blue"
        case .monoSoft: "Mono Soft"
        case .nightCine: "Night Cine 800"
        case .neonTeal: "Neon Teal"
        case .sodiumLamp: "Sodium Lamp"
        case .monoNight: "Mono Night"
        }
    }

    var summary: String {
        switch self {
        case .warmDaylight: "따뜻한 색온도와 부드러운 하이라이트"
        case .goldenHour: "노을빛 앰버와 짙은 주변부"
        case .summerFade: "햇빛에 바랜 여름, 옅은 색과 들린 블랙"
        case .monoTriX: "높은 콘트라스트의 흑백, 굵은 그레인"
        case .rainyCool: "차가운 색온도, 낮은 채도, 들린 블랙"
        case .cloudyMatte: "흐린 날의 중성 톤, 부드러운 매트"
        case .snowBlue: "밝고 푸른 그림자, 고운 입자"
        case .monoSoft: "낮은 대비의 흑백, 안개 같은 회색"
        case .nightCine: "청록 그림자와 붉은 번짐, 강한 그레인"
        case .neonTeal: "청록 그림자와 분홍 네온, 번지는 불빛"
        case .sodiumLamp: "주황 가로등 아래의 밤, 깊은 주변부"
        case .monoNight: "거친 입자와 깊은 블랙의 밤 흑백"
        }
    }

    /// 다이얼 스와치(대각 그라데이션 두 색)
    var swatch: [Color] {
        switch self {
        case .warmDaylight: [Color(hex: 0xFFC47A), Color(hex: 0xE0626B)]
        case .rainyCool: [Color(hex: 0xB7C4D2), Color(hex: 0x4A566B)]
        case .nightCine: [Color(hex: 0x3DDBD9), Color(hex: 0xFF4F8B)]
        case .monoTriX: [Color(hex: 0xF4F4F4), Color(hex: 0x1A1A1A)]
        case .goldenHour: [Color(hex: 0xFFB61F), Color(hex: 0xA63A1A)]
        case .summerFade: [Color(hex: 0xF4E4C1), Color(hex: 0x9CCFB4)]
        case .cloudyMatte: [Color(hex: 0xDCCBAE), Color(hex: 0x7A6F62)]
        case .snowBlue: [Color(hex: 0xF2F7FF), Color(hex: 0x6FA3E0)]
        case .monoSoft: [Color(hex: 0xE8E8E8), Color(hex: 0x8C8C8C)]
        case .neonTeal: [Color(hex: 0x2A1B5C), Color(hex: 0x19E6C1)]
        case .sodiumLamp: [Color(hex: 0xFF7A1A), Color(hex: 0x1F1A33)]
        case .monoNight: [Color(hex: 0x5E5E5E), Color(hex: 0x050505)]
        }
    }
}

/// 프레임 스타일. 프레임은 저장본에 굽지 않고 표시·내보내기 때 입힌다.
enum FrameStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case polaroid
    case film35
    case none

    var id: Self { self }

    var label: String {
        switch self {
        case .polaroid: "폴라로이드"
        case .film35: "35mm"
        case .none: "없음"
        }
    }

    var symbol: String {
        switch self {
        case .polaroid: "rectangle.portrait.bottomhalf.inset.filled"
        case .film35: "film"
        case .none: "photo"
        }
    }

    var next: FrameStyle {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }
}

/// 촬영 비율(가로:세로)
enum AspectRatio: String, CaseIterable, Identifiable, Codable, Sendable {
    case threeFour
    case fourFive

    var id: Self { self }

    var label: String {
        switch self {
        case .threeFour: "3:4"
        case .fourFive: "4:5"
        }
    }

    /// 가로 ÷ 세로
    var value: CGFloat {
        switch self {
        case .threeFour: 3.0 / 4.0
        case .fourFive: 4.0 / 5.0
        }
    }
}
