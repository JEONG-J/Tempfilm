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
}

/// 필름 프리셋 4종. 필터 값은 `FilmRenderer.apply(_:to:)` 에 있다.
enum FilmPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case warmDaylight
    case rainyCool
    case nightCine
    case monoTriX

    var id: Self { self }

    var name: String {
        switch self {
        case .warmDaylight: "Warm Daylight"
        case .rainyCool: "Rainy Cool"
        case .nightCine: "Night Cine 800"
        case .monoTriX: "Mono Tri-X"
        }
    }

    var summary: String {
        switch self {
        case .warmDaylight: "따뜻한 색온도와 부드러운 하이라이트"
        case .rainyCool: "차가운 색온도, 낮은 채도, 들린 블랙"
        case .nightCine: "청록 그림자와 붉은 번짐, 강한 그레인"
        case .monoTriX: "높은 콘트라스트의 흑백, 굵은 그레인"
        }
    }

    /// 다이얼 스와치(대각 그라데이션 두 색)
    var swatch: [Color] {
        switch self {
        case .warmDaylight: [Color(hex: 0xFFC47A), Color(hex: 0xE0626B)]
        case .rainyCool: [Color(hex: 0xB7C4D2), Color(hex: 0x4A566B)]
        case .nightCine: [Color(hex: 0x3DDBD9), Color(hex: 0xFF4F8B)]
        case .monoTriX: [Color(hex: 0xF4F4F4), Color(hex: 0x1A1A1A)]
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
