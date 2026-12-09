//
//  FilmSwapSheet.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

/// 액세서리를 누르면 뜨는 필름 교체 시트: 날씨 요약 · 프리셋 2×2 · 최근 컷
struct FilmSwapSheet: View {
    // MARK: - Property

    @Environment(LocationWeatherService.self) private var weather
    @Environment(\.dismiss) private var dismiss
    @AppStorage(StorageKey.preset) private var preset = FilmPreset.warmDaylight
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny
    @Query(Self.recentDescriptor) private var recentShots: [Shot]
    @State private var scrolledTile: FilmPreset?

    private static var recentDescriptor: FetchDescriptor<Shot> {
        var descriptor = FetchDescriptor<Shot>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 4
        return descriptor
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    weatherSummary
                    LazyVGrid(
                        columns: Array(
                            repeating: GridItem(.flexible(), spacing: Spacing.m), count: 2
                        ),
                        spacing: Spacing.m
                    ) {
                        ForEach(FilmPreset.allCases) { presetTile($0).id($0) }
                    }
                    .scrollTargetLayout()
                    if !recentShots.isEmpty {
                        Text("최근 컷")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.textSecondary)
                        HStack(spacing: Spacing.s) {
                            ForEach(recentShots) { shot in
                                CutView(fileURL: shot.fileURL, maxPixel: 200)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 72)
                                    .clipShape(.rect(cornerRadius: Radius.photo))
                                    .accessibilityHidden(true)
                            }
                            ForEach(recentShots.count..<4, id: \.self) { _ in
                                Color.clear.frame(maxWidth: .infinity, maxHeight: 72)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, Spacing.xl)
            }
            .debugScrollAnchor()
            .scrollPosition(id: $scrolledTile, anchor: .center)
            .onAppear {
                // 첫 줄은 이미 보인다. 날씨 요약이 가려지지 않도록 둘째 줄부터만 맞춘다.
                if FilmPreset.allCases.firstIndex(of: preset).map({ $0 >= 2 }) == true {
                    scrolledTile = preset
                }
            }
            .navigationTitle("필름 교체")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color.surfaceSheet)
        .sensoryFeedback(.impact(weight: .light, intensity: 0.6), trigger: preset)
    }

    private var weatherSummary: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack(spacing: Spacing.m) {
                Image(systemName: weather.snapshot?.symbol ?? moodTag.symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.amber)
                    .frame(width: 40, height: 40)
                    .background(Color.amber.opacity(0.18), in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    summaryTitle
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.paper)
                    if let snapshot = weather.snapshot {
                        Text(updatedCaption(snapshot))
                            .font(.footnote)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            // 날씨를 모르면 제안하지 않는다.
            if let mood = weather.snapshot?.mood {
                Color.hairline.frame(height: 1)
                suggestionRow(mood)
            }
        }
        .padding(14)
        .background(Color.surfaceCell, in: .rect(cornerRadius: Radius.cell))
    }

    private func suggestionRow(_ mood: WeatherMood) -> some View {
        let suggested = mood.suggestedPreset
        let isEquipped = suggested == preset
        return Button {
            withAnimation(.snappy) { preset = suggested }
        } label: {
            HStack(spacing: Spacing.m) {
                Circle()
                    .fill(LinearGradient(colors: suggested.swatch, startPoint: .topLeading,
                                         endPoint: .bottomTrailing))
                    .frame(width: 20, height: 20)
                Text("\(mood.suggestionLead) \(suggested.name)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.paper)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                EquipCapsule(isEquipped: isEquipped)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            "\(mood.suggestionLead) \(suggested.name) \(isEquipped ? "장착됨" : "장착")"
        )
    }

    @ViewBuilder
    private var summaryTitle: some View {
        switch weather.state {
        case .ready(let snapshot):
            summaryReading(snapshot)
        case .loading: Text("날씨 읽는 중")
        case .denied: Text("위치 꺼짐 · \(moodTag.label)")
        case .failed: Text("날씨 없음 · \(moodTag.label)")
        }
    }

    /// "창천동 · 12°C · 맑음". 기온만 amber 각인 글꼴로 롤·헐레이션을 건다.
    /// 한 줄에 안 들어가면 동네를 윗줄로 올린다.
    private func summaryReading(_ snapshot: WeatherSnapshot) -> some View {
        let temperature = Text(CutInfo.temperatureText(snapshot.temperatureC))
            .font(.stamp(16, weight: .semibold))
            .foregroundStyle(Color.amber)
            .temperatureReading(snapshot.temperatureC)
        let condition = Text(" · \(snapshot.condition.label)")
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                if let neighborhood = snapshot.neighborhood { Text("\(neighborhood) · ") }
                temperature
                condition
            }
            .fixedSize()
            VStack(alignment: .leading, spacing: 0) {
                if let neighborhood = snapshot.neighborhood { Text(neighborhood) }
                HStack(spacing: 0) {
                    temperature
                    condition
                }
            }
        }
    }

    private func updatedCaption(_ snapshot: WeatherSnapshot) -> String {
        let time = snapshot.updatedAt.formatted(
            .dateTime.hour().minute().locale(CutInfo.korean)
        )
        return "\(time) 갱신"
    }

    // MARK: - Function

    private func presetTile(_ item: FilmPreset) -> some View {
        let isSelected = item == preset
        return Button {
            withAnimation(.snappy) { preset = item }
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s) {
                PresetSampleView(preset: item)
                    .frame(height: 92)
                    .clipShape(.rect(cornerRadius: Radius.photo))
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.paper)
                    .padding(.horizontal, Spacing.xs)
            }
            .padding(Spacing.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? Color.amber.opacity(0.12) : .surfaceCell,
                        in: .rect(cornerRadius: Radius.tile))
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: Radius.tile)
                        .strokeBorder(Color.amber, lineWidth: 1.5)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .frame(width: 24, height: 24)
                        .background(Color.amber, in: .circle)
                        .padding(14)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
