//
//  FilmLabScreen.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 필름 랩: 프리셋 장착, 프레임·비율 기본값, 무드 태그
struct FilmLabScreen: View {
    // MARK: - Property

    @Environment(LocationWeatherService.self) private var weather
    @AppStorage(StorageKey.preset) private var preset = FilmPreset.warmDaylight
    @AppStorage(StorageKey.frame) private var frame = FrameStyle.polaroid
    @AppStorage(StorageKey.ratio) private var ratio = AspectRatio.threeFour
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny

    private var mood: WeatherMood {
        weather.snapshot?.mood ?? (weather.state == .loading ? .clear : moodTag.mood)
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                VStack(spacing: 6) {
                    ForEach(FilmPreset.allCases) { presetRow($0) }
                }
                defaultsCard
            }
            .padding(.horizontal, 20)
            .padding(.bottom, Spacing.xl)
        }
        .debugScrollAnchor()
        .background { MeshBackground(mood: mood) }
        .navigationTitle("필름 랩")
        .sensoryFeedback(.selection, trigger: preset)
    }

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
                Label(isEquipped ? "장착됨" : "장착", systemImage: isEquipped ? "checkmark" : "plus")
                    .labelStyle(EquipLabelStyle(showsIcon: isEquipped))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isEquipped ? Color.ink : .paper)
                    .padding(.vertical, 7)
                    .padding(.horizontal, Spacing.m)
                    .background(isEquipped ? Color.amber : .glassFillStrong, in: .capsule)
                    .fixedSize()
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isEquipped ? "\(item.name) 장착됨" : "\(item.name) 장착")
        }
        .padding(6)
        .padding(.trailing, 6)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.cell))
        .overlay {
            if isEquipped {
                RoundedRectangle(cornerRadius: Radius.cell)
                    .strokeBorder(Color.amber.opacity(0.6), lineWidth: 1)
            }
        }
    }

    private var defaultsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("기본값")
                .font(.headline)
                .foregroundStyle(Color.paper)
            settingRow("프레임") {
                GlassSegmentedPicker(
                    options: FrameStyle.allCases, selection: $frame, title: \.label, height: 34
                )
            }
            settingRow("비율") {
                GlassSegmentedPicker(
                    options: AspectRatio.allCases, selection: $ratio, title: \.label, height: 34
                )
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("무드 태그")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.paper)
                Text("위치를 쓸 수 없을 때 스탬프에 들어가요")
                    .font(.caption)
                    .foregroundStyle(Color.textTertiary)
            }
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s), count: 3),
                spacing: Spacing.s
            ) {
                ForEach(MoodTag.allCases) { moodChip($0) }
            }
        }
        .padding(14)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.card))
    }

    // MARK: - Function

    private func settingRow(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        let label = Text(title)
            .font(.subheadline)
            .foregroundStyle(Color.textSecondary)
        let picker = content()
        // 좁은 기기에서 "폴라로이드"가 쪼개지지 않게, 한 줄에 안 들어가면 제목을 위로 올린다.
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                label.frame(width: 52, alignment: .leading)
                picker
            }
            VStack(alignment: .leading, spacing: 6) {
                label
                picker
            }
        }
    }

    private func moodChip(_ tag: MoodTag) -> some View {
        let isSelected = tag == moodTag
        return Button {
            moodTag = tag
        } label: {
            HStack(spacing: Spacing.xs) {
                Image(systemName: tag.symbol)
                    .font(.system(size: 14))
                Text(tag.label)
                    .font(.footnote)
            }
            .foregroundStyle(isSelected ? Color.amber : .paper)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 32)
            .background(isSelected ? Color.amber.opacity(0.15) : .glassFill, in: .capsule)
            .overlay {
                if isSelected { Capsule().strokeBorder(Color.amber, lineWidth: 1) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 장착됨일 때만 체크 아이콘을 보인다.
private struct EquipLabelStyle: LabelStyle {
    let showsIcon: Bool

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            if showsIcon { configuration.icon }
            configuration.title
        }
    }
}
