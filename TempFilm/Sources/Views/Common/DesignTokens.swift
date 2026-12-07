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

extension Font {
    /// 각인·숫자용 SF Mono
    static func stamp(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}
