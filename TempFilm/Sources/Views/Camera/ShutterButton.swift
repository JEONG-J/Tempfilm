//
//  ShutterButton.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 셔터. paper 링 + 방사형 원판, 누르면 스프링으로 눌린다.
/// 현상 중에는 원판이 흐려지고 링 위로 amber 호가 돈다.
struct ShutterButton: View {
    let size: CGFloat
    var isDeveloping = false
    let action: () -> Void

    @ReducedMotion private var reducesMotion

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
                    .opacity(isDeveloping ? 0.6 : 1)
                if isDeveloping {
                    developingRing
                        .transition(.opacity)
                }
            }
            .frame(width: size, height: size)
            .animation(.easeInOut(duration: 0.2), value: isDeveloping)
        }
        .buttonStyle(ShutterPressStyle())
        .accessibilityLabel("셔터")
        .accessibilityValue(isDeveloping ? "현상 중" : "")
    }

    @ViewBuilder
    private var developingRing: some View {
        if reducesMotion {
            Circle()
                .strokeBorder(Color.amber.opacity(0.4), lineWidth: 4)
        } else {
            TimelineView(.animation) { timeline in
                let turn = timeline.date.timeIntervalSinceReferenceDate
                    .truncatingRemainder(dividingBy: 1)
                Circle()
                    .inset(by: 2)
                    .trim(from: 0, to: 0.25)
                    .stroke(Color.amber, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(turn * 360 - 90))
            }
        }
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
