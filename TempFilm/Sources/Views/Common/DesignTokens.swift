//
//  DesignTokens.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// design/HANDOFF.md §2 토큰. 값은 여기에만 둔다.
extension Color {
    static let ink = Color(hex: 0x0E0C0B)
    static let paper = Color(hex: 0xF6F1E7)
    static let paperInk = Color(hex: 0x2B2723)
    static let amber = Color(hex: 0xFF9A3C)
    static let surfaceSheet = Color(hex: 0x1B1816)
    static let statusOn = Color(hex: 0x5BD17A)

    static let textSecondary = Color.paper.opacity(0.7)
    static let textTertiary = Color.paper.opacity(0.5)
    static let glassFill = Color.white.opacity(0.12)
    static let glassFillStrong = Color.white.opacity(0.2)
    static let surfaceCell = Color.white.opacity(0.07)
    static let hairline = Color.white.opacity(0.12)

    /// 빛 전용 색. 글자에는 쓰지 않는다(교체 시트 아이콘 예외).
    static let undeveloped = Color(hex: 0x3D4A4C)
    static let safelight = Color(hex: 0xD8452F)
    static let leakCore = Color(hex: 0xFFD08A)
    /// 밝은 메시 위 셀·글래스 틴트. 가장 밝은 메시 점에서도 paper 대비를 지킨다.
    static let surfaceCellOnMesh = Color.ink.opacity(0.62)
    static let glassTintInk = Color.ink.opacity(0.4)

    /// 기온 램프(글로우·빛샘 전용). 스톱 사이는 sRGB 선형 보간, 양 끝은 고정.
    /// 기온을 모르면 amber.
    static func thermal(_ celsius: Double?) -> Color {
        guard let celsius else { return .amber }
        let stops: [(celsius: Double, hex: UInt32)] = [
            (-10, 0x7AA7FF), (0, 0xA8D8F0), (10, 0xFFD08A), (20, 0xFF9A3C), (30, 0xFF5B3A),
        ]
        let clamped = min(max(celsius, stops[0].celsius), stops[stops.count - 1].celsius)
        let upper = stops.firstIndex { $0.celsius >= clamped } ?? stops.count - 1
        let lower = max(upper - 1, 0)
        let span = stops[upper].celsius - stops[lower].celsius
        let fraction = span == 0 ? 0 : (clamped - stops[lower].celsius) / span
        func channel(_ hex: UInt32, _ shift: UInt32) -> Double {
            Double((hex >> shift) & 0xFF) / 255
        }
        func mix(_ shift: UInt32) -> Double {
            let from = channel(stops[lower].hex, shift)
            return from + (channel(stops[upper].hex, shift) - from) * fraction
        }
        return Color(.sRGB, red: mix(16), green: mix(8), blue: mix(0))
    }

    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

enum Spacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
}

enum Radius {
    static let cut: CGFloat = 4
    static let photo: CGFloat = 12
    static let field: CGFloat = 16
    static let tile: CGFloat = 18
    static let cell: CGFloat = 20
    static let card: CGFloat = 24
}

enum Motion {
    /// 인화 reveal 길이(s). 구간 곡선은 §6 S1-b 표의 keyframe 이 정한다.
    static let develop: TimeInterval = 1.8
    /// 셔터 빛샘 길이(s): 상승 0.12 easeOut + 하강 0.43 easeIn
    static let leak: TimeInterval = 0.55
    static let count = Animation.smooth(duration: 0.8)
    /// halo 호흡 주기(s)
    static let ambientPeriod: TimeInterval = 14
    /// 동작 줄이기·저전력일 때 큰 모션 대신 쓰는 크로스페이드
    static let reduced = Animation.easeInOut(duration: 0.3)
}

extension Font {
    /// 각인·숫자용 SF Mono
    static func stamp(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}
