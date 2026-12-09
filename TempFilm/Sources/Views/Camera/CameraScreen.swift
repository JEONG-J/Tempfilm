//
//  CameraScreen.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

/// 카메라 탭: 뷰파인더 · 각인 미리보기 · 촬영 행
struct CameraScreen: View {
    // MARK: - Property

    @Binding var selectedTab: AppTab
    @Binding var developedShot: Shot?
    @Binding var isSettingsPresented: Bool

    @Environment(CameraEngine.self) private var camera
    @Environment(LocationWeatherService.self) private var weather
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    @AppStorage(StorageKey.preset) private var preset = FilmPreset.warmDaylight
    @AppStorage(StorageKey.frame) private var frame = FrameStyle.polaroid
    @AppStorage(StorageKey.ratio) private var ratio = AspectRatio.threeFour
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny

    @Query(Self.latestDescriptor) private var latestShots: [Shot]

    @State private var shutterCount = 0
    @State private var isCompact = false
    @State private var viewfinderWidth: CGFloat = 0
    /// 제안 칩을 닫은 무드. 앱을 다시 실행하기 전까지 숨긴다.
    @State private var dismissedMoods: Set<WeatherMood> = []
    /// 디스크 저장에 실패한 컷. 버리지 않고 다시 시도할 수 있게 들고 있는다.
    @State private var unsavedCut: (image: CGImage, info: CutInfo)?
    @State private var errorMessage: String?

    private static var latestDescriptor: FetchDescriptor<Shot> {
        var descriptor = FetchDescriptor<Shot>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return descriptor
    }

    private var currentInfo: CutInfo {
        CutInfo(preset: preset, frame: frame, weather: weather.snapshot, moodTag: moodTag)
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: Spacing.s) {
            viewfinder
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            stampPreview
            captureRow
        }
        .padding(.horizontal, 18)
        .padding(.top, Spacing.s)
        .padding(.bottom, isCompact ? Spacing.xs : Spacing.s)
        .background(Color.ink.ignoresSafeArea())
        .onGeometryChange(for: Bool.self) { $0.size.height < 560 } action: { isCompact = $0 }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                WeatherBadge { isSettingsPresented = true }
            }
            ToolbarSpacer(.flexible)
            ToolbarItem(placement: .topBarTrailing) {
                Button("설정", systemImage: "gearshape") { isSettingsPresented = true }
            }
        }
        .task { await camera.start() }
        .onDisappear { Task { await camera.stop() } }
        .sensoryFeedback(.impact(weight: .heavy), trigger: shutterCount)
        .alert(
            "컷을 남기지 못했어요",
            isPresented: Binding(
                get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
            )
        ) {
            if unsavedCut != nil {
                Button("다시 시도") { Task { await storeUnsavedCut() } }
                Button("버리기", role: .destructive) { unsavedCut = nil }
            } else {
                Button("확인", role: .cancel) {}
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Viewfinder

    private var viewfinder: some View {
        ZStack {
            switch camera.status {
            case .unauthorized, .failed:
                cameraUnavailable
            case .idle, .running:
                FilmPreviewView(frames: camera.frames, preset: preset)
            }
        }
        .overlay {
            Color.black
                .keyframeAnimator(initialValue: 0.0, trigger: shutterCount) { content, value in
                    content.opacity(value)
                } keyframes: { _ in
                    CubicKeyframe(1, duration: 0.04)
                    CubicKeyframe(0, duration: 0.2)
                }
                .allowsHitTesting(false)
        }
        .overlay { viewfinderControls }
        .clipShape(.rect(cornerRadius: Radius.card))
        .aspectRatio(ratio.value, contentMode: .fit)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewfinderWidth = $0 }
        .animation(.snappy, value: ratio)
    }

    private var cameraUnavailable: some View {
        ContentUnavailableView {
            Label("카메라를 쓸 수 없어요", systemImage: "camera.slash")
        } description: {
            Text(camera.status == .unauthorized
                 ? "설정 앱에서 카메라 접근을 허용하면 바로 찍을 수 있어요."
                 : "카메라를 시작하지 못했어요. 앱을 다시 열어 주세요.")
        } actions: {
            if camera.status == .unauthorized {
                Button("설정 열기") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                    .buttonStyle(.glassProminent)
            }
        }
        .background(Color.surfaceSheet)
    }

    private var viewfinderControls: some View {
        GlassEffectContainer(spacing: 0) {
            VStack(spacing: Spacing.s) {
                HStack {
                    Button {
                        camera.isFlashOn.toggle()
                    } label: {
                        Image(systemName: camera.isFlashOn ? "bolt.fill" : "bolt.slash")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(camera.isFlashOn ? Color.amber : .paper)
                            .contentTransition(.symbolEffect(.replace))
                            .frame(width: 40, height: 40)
                            .contentShape(.rect.inset(by: -2))
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel(camera.isFlashOn ? "플래시 켜짐" : "플래시 꺼짐")

                    Spacer()

                    Button {
                        ratio = ratio == .threeFour ? .fourFive : .threeFour
                    } label: {
                        Text(ratio.label)
                            .font(.stamp(14, weight: .semibold))
                            .foregroundStyle(Color.paper)
                            .contentTransition(.numericText())
                            .padding(.horizontal, 14)
                            .frame(height: 40)
                            .contentShape(.rect.inset(by: -2))
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .accessibilityLabel("비율 \(ratio.label)")
                }
                Spacer()
                // 날씨를 모르면 제안하지 않는다. 카메라를 못 쓰면 칩이 "설정 열기" 를 가린다.
                if camera.status != .unauthorized, camera.status != .failed,
                   let mood = weather.snapshot?.mood,
                   let suggested = mood.chipPreset(current: preset, dismissed: dismissedMoods) {
                    suggestionChip(mood: mood, suggested: suggested)
                        .transition(.opacity)
                }
                FilmDial(selection: $preset, isCompact: viewfinderWidth < 300)
                    .frame(height: 48)
            }
            .padding(Spacing.m)
        }
    }

    private func suggestionChip(mood: WeatherMood, suggested: FilmPreset) -> some View {
        let lead = Text(mood.suggestionLead).foregroundStyle(Color.textSecondary)
        let name = Text(suggested.name)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.paper)
        return HStack(spacing: Spacing.s) {
            Circle()
                .fill(LinearGradient(colors: suggested.swatch, startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .frame(width: 24, height: 24)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.xs) {
                    lead.font(.footnote)
                    name
                }
                .fixedSize()
                VStack(alignment: .leading, spacing: 0) {
                    lead.font(.caption2)
                    name
                }
                .fixedSize()
            }
            .accessibilityElement(children: .combine)
            Button {
                withAnimation(.snappy) { preset = suggested }
            } label: {
                EquipCapsule()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(suggested.name) 장착")
            Button {
                withAnimation(.snappy) { _ = dismissedMoods.insert(mood) }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 28, height: 28)
                    .contentShape(.rect.inset(by: -8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("필름 제안 닫기")
        }
        .padding(EdgeInsets(top: 5, leading: 6, bottom: 5, trailing: 5))
        .glassEffect(.regular, in: .capsule)
    }

    // MARK: - Stamp, capture row

    private var stampPreview: some View {
        let info = currentInfo
        let hero = Text(info.stampHero ?? "")
            .font(info.hasTemperature
                  ? .stamp(15, weight: .semibold) : .system(size: 14, weight: .semibold))
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            Circle()
                .fill(Color.amber)
                .frame(width: 5, height: 5)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                    hero
                    Text(info.stampDetailLines.joined(separator: " · "))
                        .font(.stamp(12))
                }
                .fixedSize()
                VStack(spacing: 2) {
                    hero
                    Text(info.stampDetailLines.joined(separator: "\n"))
                        .font(.stamp(12))
                        .multilineTextAlignment(.center)
                }
            }
            .foregroundStyle(Color.amber)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("각인 미리보기 \(info.stampLine)")
    }

    private var captureRow: some View {
        let shutter: CGFloat = isCompact ? 64 : 76
        let side: CGFloat = isCompact ? 48 : 52
        let slot: CGFloat = isCompact ? 58 : 64
        return GlassEffectContainer {
            HStack {
                latestSlot(size: slot)
                Spacer()
                ShutterButton(size: shutter) { Task { await shoot() } }
                    .disabled(camera.status != .running || camera.isDeveloping)
                Spacer()
                Button {
                    withAnimation(.snappy) { frame = frame.next }
                } label: {
                    Image(systemName: frame.symbol)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Color.paper)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: side, height: side)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .accessibilityLabel("프레임 \(frame.label)")
                .accessibilityHint("눌러서 다음 프레임으로 바꿔요")
                .frame(width: slot)
            }
            .padding(.horizontal, isCompact ? 10 : 6)
        }
        .frame(height: shutter + 4)
    }

    private func latestSlot(size: CGFloat) -> some View {
        Button {
            selectedTab = .darkroom
        } label: {
            Group {
                if let shot = latestShots.first {
                    CutView(fileURL: shot.fileURL, maxPixel: 160)
                        .frame(width: size * 0.56, height: size * 0.66)
                        .clipped()
                        .padding([.horizontal, .top], 3)
                        .padding(.bottom, 9)
                        .background(Color.paper, in: .rect(cornerRadius: 2))
                        .rotationEffect(.degrees(6))
                } else {
                    Image(systemName: "photo.stack")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("최근 컷, 현상소로 가기")
    }

    // MARK: - Function

    private func shoot() async {
        guard !camera.isDeveloping else { return }
        shutterCount += 1
        var info = currentInfo
        do {
            let image = try await camera.develop(preset: info.preset, ratio: ratio)
            info.createdAt = .now
            unsavedCut = (image, info)
            await storeUnsavedCut()
        } catch {
            errorMessage = "현상하지 못했어요. 다시 찍어 주세요."
        }
    }

    private func storeUnsavedCut() async {
        guard let cut = unsavedCut else { return }
        do {
            let fileName = try await Shot.writeFile(cut.image)
            let shot = Shot(info: cut.info, fileName: fileName)
            modelContext.insert(shot)
            unsavedCut = nil
            developedShot = shot
        } catch {
            errorMessage = "기기 저장 공간을 확인한 뒤 다시 시도해 주세요."
        }
    }
}
