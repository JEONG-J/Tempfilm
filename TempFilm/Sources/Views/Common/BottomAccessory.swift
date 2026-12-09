//
//  BottomAccessory.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

/// 탭 바 위 액세서리: 장착 필름 · 동네 날씨 · 오늘 찍은 컷 수. 누르면 필름 교체 시트.
struct BottomAccessory: View {
    // MARK: - Property

    let onTap: () -> Void

    @Environment(CameraEngine.self) private var camera
    @Environment(LocationWeatherService.self) private var weather
    @AppStorage(StorageKey.preset) private var preset = FilmPreset.warmDaylight
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny
    @Query private var todayShots: [Shot]
    @ReducedMotion private var reducesMotion

    init(onTap: @escaping () -> Void) {
        self.onTap = onTap
        // shortcut: 앱을 켠 날 0시 기준이라 자정을 넘겨 켜 두면 전날 컷도 센다. 날짜 변경 알림을 받으면 고친다.
        let start = Calendar.current.startOfDay(for: .now)
        _todayShots = Query(filter: #Predicate<Shot> { $0.createdAt >= start })
    }

    private var weatherText: String {
        switch weather.state {
        case .ready(let snapshot): snapshot.summary
        case .loading: "날씨 읽는 중"
        case .denied, .failed: moodTag.label
        }
    }

    // MARK: - Body

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: "film")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.amber)
                    .frame(width: 26, height: 26)
                    .background {
                        if camera.isDeveloping {
                            Safelight(reducesMotion: reducesMotion)
                        } else {
                            Circle().fill(Color.amber.opacity(0.18))
                        }
                    }
                if camera.isDeveloping {
                    Text("현상 중…")
                        .font(.footnote.weight(.semibold))
                    DevelopingBar(reducesMotion: reducesMotion)
                    Spacer(minLength: 0)
                } else {
                    ViewThatFits(in: .horizontal) {
                        Text("\(preset.name) · \(weatherText) · \(todayShots.count)컷")
                            .font(.footnote.weight(.semibold))
                            .fixedSize()
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(preset.name) · \(todayShots.count)컷")
                                .font(.footnote.weight(.semibold))
                            Text(weatherText)
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .foregroundStyle(Color.paper)
            .padding(.horizontal, Spacing.l)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(camera.isDeveloping
            ? "현상 중"
            : "\(preset.name), \(weatherText), 오늘 \(todayShots.count)컷")
        .accessibilityHint("필름 교체 시트를 열어요")
    }
}

/// 현상 중 진행 표시(56×4). 진행률을 알 수 없어 앞뒤로 오간다.
/// 동작 줄이기면 40% 채운 채로 멈춘다.
private struct DevelopingBar: View {
    let reducesMotion: Bool
    @State private var isAtEnd = false

    var body: some View {
        Capsule()
            .fill(Color.glassFillStrong)
            .frame(width: 56, height: 4)
            .overlay(alignment: isAtEnd ? .trailing : .leading) {
                Capsule()
                    .fill(Color.amber)
                    .frame(width: 56 * 0.4, height: 4)
            }
            .onAppear {
                guard !reducesMotion else { return }
                withAnimation(.easeInOut(duration: 0.6).repeatForever()) { isAtEnd = true }
            }
            .accessibilityHidden(true)
    }
}

/// 현상 중 아이콘 원: 암실 세이프라이트처럼 맥동한다. 동작 줄이기면 중간 밝기로 멈춘다.
private struct Safelight: View {
    let reducesMotion: Bool

    var body: some View {
        if reducesMotion {
            Circle().fill(Color.safelight.opacity(0.25))
        } else {
            Circle()
                .fill(Color.safelight)
                .phaseAnimator([0.35, 0.15]) { content, opacity in
                    content.opacity(opacity)
                } animation: { _ in
                    .easeInOut(duration: 1.2)
                }
        }
    }
}
