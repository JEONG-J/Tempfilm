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
                        ForEach(FilmPreset.allCases) { presetTile($0) }
                    }
                    if !recentShots.isEmpty {
                        Text("최근 컷")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.textSecondary)
                        HStack(spacing: Spacing.s) {
                            ForEach(recentShots) { shot in
                                CutView(fileURL: shot.fileURL, maxPixel: 200)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 72)
                                    .clipShape(.rect(cornerRadius: 8))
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
            .navigationTitle("필름 교체")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .sensoryFeedback(.selection, trigger: preset)
    }

    private var weatherSummary: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: weather.snapshot?.symbol ?? moodTag.symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.amber)
                .frame(width: 40, height: 40)
                .background(Color.amber.opacity(0.18), in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(summaryTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.paper)
                Text(summaryCaption)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.surfaceCell, in: .rect(cornerRadius: Radius.cell))
        .accessibilityElement(children: .combine)
    }

    private var summaryTitle: String {
        switch weather.state {
        case .ready(let snapshot):
            [
                snapshot.neighborhood,
                CutInfo.temperatureText(snapshot.temperatureC),
                snapshot.condition.label
            ]
                .compactMap(\.self).joined(separator: " · ")
        case .loading: "날씨 읽는 중"
        case .denied: "위치 꺼짐 · \(moodTag.label)"
        case .failed: "날씨 없음 · \(moodTag.label)"
        }
    }

    private var summaryCaption: String {
        let mood = weather.snapshot?.mood ?? moodTag.mood
        let suggestion = "\(mood.suggestionLead) \(mood.suggestedPreset.name)"
        guard let snapshot = weather.snapshot else { return suggestion }
        let time = snapshot.updatedAt.formatted(
            .dateTime.hour().minute().locale(CutInfo.korean)
        )
        return "\(time) 갱신 · \(suggestion)"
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
