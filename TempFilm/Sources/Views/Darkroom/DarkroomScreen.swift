//
//  DarkroomScreen.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import PhotosUI
import SwiftData
import SwiftUI

/// 현상소: 날짜별 필름 롤
struct DarkroomScreen: View {
    // MARK: - Property

    @Binding var selectedTab: AppTab

    @Environment(LocationWeatherService.self) private var weather
    @Environment(\.modelContext) private var modelContext
    @AppStorage(StorageKey.preset) private var preset = FilmPreset.warmDaylight
    @AppStorage(StorageKey.frame) private var frame = FrameStyle.polaroid
    @AppStorage(StorageKey.ratio) private var ratio = AspectRatio.threeFour
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny
    @AppStorage(StorageKey.stampsNeighborhood) private var stampsNeighborhood = true

    @Query(sort: \Shot.createdAt, order: .reverse) private var shots: [Shot]

    @State private var pickedItem: PhotosPickerItem?
    @State private var isImporting = false
    @State private var importError: String?

    private var rolls: [(day: Date, shots: [Shot])] {
        let calendar = Calendar.current
        var result: [(day: Date, shots: [Shot])] = []
        for shot in shots {
            let day = calendar.startOfDay(for: shot.createdAt)
            if result.last?.day == day {
                result[result.count - 1].shots.append(shot)
            } else {
                result.append((day, [shot]))
            }
        }
        return result
    }

    private var mood: WeatherMood {
        weather.snapshot?.mood ?? (weather.state == .loading ? .clear : moodTag.mood)
    }

    // MARK: - Body

    var body: some View {
        Group {
            if shots.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: Spacing.xl) {
                        ForEach(Array(rolls.enumerated()), id: \.element.day) { index, roll in
                            rollSection(roll.day, roll.shots, isLatest: index == 0)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, Spacing.xl)
                }
                .debugScrollAnchor()
            }
        }
        .background { MeshBackground(mood: shots.isEmpty ? .cloudy : mood) }
        .navigationTitle("현상소")
        .navigationDestination(for: Shot.self) { CutDetailScreen(shot: $0) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                let isImporting = isImporting
                PhotosPicker(selection: $pickedItem, matching: .images) {
                    if isImporting {
                        ProgressView()
                    } else {
                        Label("앨범에서 가져와 현상", systemImage: "photo.badge.plus")
                    }
                }
                .disabled(isImporting)
            }
        }
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            Task { await importPhoto(item) }
        }
        .sensoryFeedback(.error, trigger: importError) { _, error in error != nil }
        .alert(
            "가져오지 못했어요",
            isPresented: Binding(
                get: { importError != nil }, set: { if !$0 { importError = nil } }
            )
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(importError ?? "")
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            VStack(spacing: Spacing.xl) {
                ZStack {
                    emptyPolaroid.rotationEffect(.degrees(-9)).opacity(0.75)
                    emptyPolaroid.rotationEffect(.degrees(6)).opacity(0.75)
                    emptyPolaroid.rotationEffect(.degrees(-2))
                }
                .padding(.bottom, Spacing.s)
                Text("아직 현상한 컷이 없어요")
                    .font(.title2.bold())
                    .foregroundStyle(Color.paper)
            }
        } description: {
            Text("셔터를 누르면 그날의 날씨와 함께 여기에 쌓여요")
                .foregroundStyle(Color.textSecondary)
        } actions: {
            Button {
                selectedTab = .camera
            } label: {
                Label("카메라로 가기", systemImage: "camera")
                    .font(.headline)
                    .padding(.horizontal, Spacing.s)
                    .frame(minHeight: 50)
            }
            .buttonStyle(.glassProminent)
            .tint(.amber)
            .foregroundStyle(Color.ink)
        }
    }

    private var emptyPolaroid: some View {
        Rectangle()
            .fill(Color.ink.opacity(0.85))
            .frame(width: 136, height: 146)
            .padding([.horizontal, .top], 7)
            .padding(.bottom, 30)
            .background(Color.paper, in: .rect(cornerRadius: Radius.cut))
            .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
    }

    private func rollSection(_ day: Date, _ shots: [Shot], isLatest: Bool) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                Text(rollTitle(day, shots))
                    .font(.headline)
                    .foregroundStyle(Color.paper)
                Text("\(shots.count)컷")
                    .font(.stamp(12, weight: .semibold))
                    .foregroundStyle(Color.paper)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 10)
                    .background(Color.surfaceCellOnMesh, in: .capsule)
            }
            .accessibilityElement(children: .combine)

            if isLatest {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 20), count: 2),
                          spacing: 20) {
                    ForEach(Array(shots.enumerated()), id: \.element.id) { index, shot in
                        cutLink(shot)
                            .rotationEffect(.degrees(index.isMultiple(of: 2) ? 2.5 : -2))
                    }
                }
                .padding(.vertical, Spacing.xs)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
                          spacing: 10) {
                    ForEach(shots) { cutLink($0) }
                }
                .padding(Spacing.m)
                .background(Color.surfaceSheet, in: .rect(cornerRadius: Radius.card))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.card)
                        .strokeBorder(Color.hairline, lineWidth: 1)
                }
            }
        }
    }

    private func cutLink(_ shot: Shot) -> some View {
        let info = shot.info.showingNeighborhood(stampsNeighborhood)
        return NavigationLink(value: shot) {
            CutView(fileURL: shot.fileURL, info: info, maxPixel: 600)
                .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(shot.preset.name) 컷, \(info.stampLine)")
    }

    // MARK: - Function

    /// "12월 7일 · 창천동". 동네는 그 롤에 처음 남은 동네.
    private func rollTitle(_ day: Date, _ shots: [Shot]) -> String {
        let title = CutInfo.dayTitle(day)
        guard stampsNeighborhood else { return title }
        return shots.compactMap(\.neighborhood).last.map { "\(title) · \($0)" } ?? title
    }

    /// 앨범 사진 현상. 찍은 날짜(EXIF)와 무드 태그만 각인하고 지금 날씨는 붙이지 않는다.
    private func importPhoto(_ item: PhotosPickerItem) async {
        isImporting = true
        defer {
            isImporting = false
            pickedItem = nil
        }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw FilmRenderer.RenderError.failed
            }
            let developed = try await FilmRenderer.developImported(
                data, preset: preset, ratio: ratio
            )
            let info = CutInfo(
                createdAt: developed.capturedAt ?? .now, preset: preset, frame: frame,
                moodTag: moodTag
            )
            let fileName = try await Shot.writeFile(developed.image)
            modelContext.insert(Shot(info: info, fileName: fileName))
        } catch {
            importError = "다른 사진을 골라 다시 시도해 주세요."
        }
    }
}
