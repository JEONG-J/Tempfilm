//
//  FilmLabScreen.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 필름 랩: 날씨 계열별 필름 도감과 장착
struct FilmLabScreen: View {
    // MARK: - Property

    @Environment(LocationWeatherService.self) private var weather
    @AppStorage(StorageKey.preset) private var preset = FilmPreset.warmDaylight
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny

    private var mood: WeatherMood {
        weather.snapshot?.mood ?? (weather.state == .loading ? .clear : moodTag.mood)
    }

    /// "오늘" 태그를 붙일 계열. 읽는 중이면 없다.
    private var todayFamily: FilmFamily? {
        weather.state == .loading ? nil : mood.family
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                ForEach(FilmFamily.allCases) { family in
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        FamilyHeader(
                            family: family, isToday: family == todayFamily, onMesh: true
                        )
                        VStack(spacing: 6) {
                            ForEach(family.presets) { presetRow($0) }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, Spacing.xl)
        }
        .debugScrollAnchor()
        .background { MeshBackground(mood: mood) }
        .navigationTitle("필름 랩")
        .sensoryFeedback(.impact(weight: .light, intensity: 0.6), trigger: preset)
    }

    // MARK: - Function

    private func presetRow(_ item: FilmPreset) -> some View {
        let isEquipped = item == preset
        return HStack(spacing: Spacing.m) {
            PresetSampleView(preset: item)
                .frame(width: 40, height: 50)
                .clipShape(.rect(cornerRadius: Radius.cut))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.paper)
                Text(item.summary)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                withAnimation(.snappy) { preset = item }
            } label: {
                EquipCapsule(isEquipped: isEquipped)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isEquipped ? "\(item.name) 장착됨" : "\(item.name) 장착")
        }
        .padding(6)
        .padding(.trailing, 6)
        .background(Color.surfaceCellOnMesh, in: .rect(cornerRadius: Radius.cell))
        .overlay {
            if isEquipped {
                RoundedRectangle(cornerRadius: Radius.cell)
                    .strokeBorder(Color.amber.opacity(0.6), lineWidth: 1)
            }
        }
    }
}
