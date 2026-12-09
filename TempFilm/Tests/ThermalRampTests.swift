//
//  ThermalRampTests.swift
//  TempFilm
//
//  Created by euijjang97 on 2026. 12. 9.
//

import SwiftUI
import Testing
import UIKit
@testable import TempFilm

@Suite("thermal 램프")
struct ThermalRampTests {
    @Test(
        "스톱 사이는 sRGB 선형 보간, 양 끝은 고정, 기온이 없으면 amber",
        arguments: [
            (-5.0 as Double?, 0x91C0F8 as UInt32),
            (5, 0xD4D4BD),
            (12, 0xFFC57A),
            (28, 0xFF683A),
            (20, 0xFF9A3C),
            (-40, 0x7AA7FF),
            (45, 0xFF5B3A),
            (nil, 0xFF9A3C),
        ]
    )
    func ramp(celsius: Double?, expected: UInt32) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        UIColor(Color.thermal(celsius)).getRed(&red, green: &green, blue: &blue, alpha: nil)

        let channels = [red, green, blue].map { Int(($0 * 255).rounded()) }
        let wanted = [16, 8, 0].map { Int((expected >> UInt32($0)) & 0xFF) }
        #expect(zip(channels, wanted).allSatisfy { abs($0 - $1) <= 1 })
    }
}
