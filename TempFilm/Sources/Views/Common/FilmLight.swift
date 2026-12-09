//
//  FilmLight.swift
//  TempFilm
//
//  Created by euijjang97 on 2026. 12. 9.
//

import SwiftUI

/// 동작 줄이기나 저전력 모드면 `true`. 늘 도는 모션은 멈추고 큰 모션은 `Motion.reduced` 로 바꾼다.
@MainActor
@propertyWrapper
struct ReducedMotion: DynamicProperty {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // shortcut: 저전력 모드는 화면을 다시 그릴 때 읽는다. 켜는 순간 멈춰야 하면 전원 상태 알림을 구독한다.
    var wrappedValue: Bool {
        reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled
    }
}

extension View {
    /// 기온 글자: 값이 바뀌면 숫자가 롤하고(S2), 그날 기온 색 헐레이션을 늘 두른다.
    /// 기온이 없으면(무드 태그) 아무것도 하지 않는다.
    func temperatureReading(_ celsius: Double?) -> some View {
        modifier(TemperatureReading(celsius: celsius))
    }
}

private struct TemperatureReading: ViewModifier {
    let celsius: Double?
    @ReducedMotion private var reducesMotion

    func body(content: Content) -> some View {
        if let celsius {
            content
                .contentTransition(reducesMotion ? .opacity : .numericText(value: celsius))
                .shadow(color: Color.thermal(celsius).opacity(0.6), radius: 8)
                .animation(reducesMotion ? Motion.reduced : Motion.count, value: celsius)
        } else {
            content
        }
    }
}
