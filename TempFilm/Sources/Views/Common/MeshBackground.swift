//
//  MeshBackground.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 날씨 무드 MeshGradient. 가운데 점이 천천히 흐르고, 동작 줄이기면 멈춘다.
struct MeshBackground: View {
    // MARK: - Property

    let mood: WeatherMood
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            MeshGradient(
                width: 3, height: 3,
                points: points(time),
                colors: mood.colors
            )
        }
        .overlay {
            LinearGradient(
                stops: [
                    .init(color: .ink.opacity(0.55), location: 0),
                    .init(color: .ink.opacity(0), location: 0.32),
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
        .animation(.easeInOut(duration: 1.2), value: mood)
        .ignoresSafeArea()
    }

    // MARK: - Function

    private func points(_ time: TimeInterval) -> [SIMD2<Float>] {
        let x = Float(0.62 + 0.06 * sin(time / 6))
        let y = Float(0.42 + 0.05 * cos(time / 7))
        return [
            [0, 0], [0.5, 0], [1, 0],
            [0, 0.5], [x, y], [1, 0.5],
            [0, 1], [0.5, 1], [1, 1],
        ]
    }
}
