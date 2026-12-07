//
//  ShutterButton.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 셔터. paper 링 + 방사형 원판, 누르면 스프링으로 눌린다.
struct ShutterButton: View {
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .strokeBorder(Color.paper, lineWidth: 4)
                Circle()
                    .fill(RadialGradient(
                        colors: [.white, Color(hex: 0xECE4D4)],
                        center: .center, startRadius: 0, endRadius: size * 0.4
                    ))
                    .padding(size * 0.105)
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(ShutterPressStyle())
        .accessibilityLabel("셔터")
    }
}

private struct ShutterPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .animation(
                .spring(response: 0.3, dampingFraction: 0.55), value: configuration.isPressed
            )
            .sensoryFeedback(
                .impact(weight: .light), trigger: configuration.isPressed
            ) { _, pressed in
                pressed
            }
    }
}
