//
//  BottomAccessory.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

/// 탭 바 위 필름 바: 장착 필름 · 오늘 찍은 컷 수 · 날씨 추천. 필름 시트를 여는 유일한 진입점이다.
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

    /// 날씨를 읽었으면 날씨 무드, 못 읽었으면 고른 무드 태그 기준. 읽는 중에는 권하지 않는다.
    private var recommendation: (lead: String, preset: FilmPreset)? {
        let mood: WeatherMood
        switch weather.state {
        case .ready(let snapshot): mood = snapshot.mood
        case .loading: return nil
        case .denied, .failed: mood = moodTag.mood
        }
        guard let suggested = mood.recommendation(excluding: preset) else { return nil }
        return (mood.suggestionLead, suggested)
    }

    // MARK: - Body

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                if camera.isDeveloping {
                    developingIcon
                    Text("현상 중…")
                        .font(.footnote.weight(.semibold))
                    DevelopingBar(reducesMotion: reducesMotion)
                    Spacer(minLength: 0)
                } else {
                    swatch(preset, size: Constants.iconSize)
                    filmText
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
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("필름 시트를 열어요")
    }

    // MARK: - Subviews

    private var developingIcon: some View {
        Image(systemName: "film")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color.amber)
            .frame(width: Constants.iconSize, height: Constants.iconSize)
            .background { Safelight(reducesMotion: reducesMotion) }
    }

    @ViewBuilder
    private var filmText: some View {
        if let recommendation {
            VStack(alignment: .leading, spacing: 0) {
                Text(preset.name)
                    .font(.footnote.weight(.semibold))
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                    swatch(recommendation.preset, size: Constants.suggestionSwatchSize)
                    suggestionText(recommendation)
                        .font(.caption)
                }
            }
        } else {
            ViewThatFits(in: .horizontal) {
                Text("\(preset.name) · 오늘 \(todayShots.count)컷")
                    .font(.footnote.weight(.semibold))
                    .fixedSize()
                VStack(alignment: .leading, spacing: 0) {
                    Text(preset.name)
                        .font(.footnote.weight(.semibold))
                    Text("오늘 \(todayShots.count)컷")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
    }

    private func suggestionText(_ suggestion: (lead: String, preset: FilmPreset)) -> Text {
        let lead = Text(suggestion.lead).foregroundStyle(Color.textSecondary)
        let name = Text(suggestion.preset.name).fontWeight(.semibold)
        return Text("\(lead) \(name)")
    }

    /// 필름 스와치 원. 어두운 끝이 있는 스와치가 판에 묻히지 않게 테두리를 두른다.
    private func swatch(_ preset: FilmPreset, size: CGFloat) -> some View {
        Circle()
            .fill(LinearGradient(colors: preset.swatch, startPoint: .topLeading,
                                 endPoint: .bottomTrailing))
            .overlay { Circle().strokeBorder(Color.hairline) }
            .frame(width: size, height: size)
            .animation(.snappy, value: preset)
    }

    private var accessibilityText: String {
        if camera.isDeveloping { return "현상 중" }
        let base = "\(preset.name), 오늘 \(todayShots.count)컷"
        guard let recommendation else { return base }
        return "\(base), \(recommendation.lead) \(recommendation.preset.name)"
    }
}

private extension BottomAccessory {
    enum Constants {
        static let iconSize: CGFloat = 26
        static let suggestionSwatchSize: CGFloat = 10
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
