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
    @ReducedMotion private var reducesMotion

    private static var latestDescriptor: FetchDescriptor<Shot> {
        var descriptor = FetchDescriptor<Shot>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// 그날 기온 빛. 날씨를 모르면 amber.
    private var glow: Color { .thermal(weather.snapshot?.temperatureC) }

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
        .background {
            CameraAmbience(glow: glow, haloOpacity: haloOpacity, reducesMotion: reducesMotion)
                .ignoresSafeArea()
        }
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
        .sensoryFeedback(.error, trigger: errorMessage) { _, message in message != nil }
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
        // 빛샘은 컨트롤 아래에 깔아야 지나가는 동안에도 컨트롤 글자 대비가 남는다.
        .overlay {
            ShutterLeak(trigger: shutterCount, glow: glow, reducesMotion: reducesMotion)
        }
        .overlay { viewfinderControls }
        .clipShape(.rect(cornerRadius: Radius.card))
        // 그림자를 프리뷰(MTKView)에 직접 걸면 매 프레임 오프스크린 렌더링이 생겨 정적 판에 건다.
        .background {
            RoundedRectangle(cornerRadius: Radius.card)
                .fill(Color.ink)
                .shadow(color: glow.opacity(0.3), radius: isCompact ? 20 : 28)
        }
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
            .temperatureReading(info.hasTemperature ? info.temperatureC : nil)
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            RecordingLED(reducesMotion: reducesMotion)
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
                ShutterButton(size: shutter, isDeveloping: camera.isDeveloping) {
                    Task { await shoot() }
                }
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

    /// §7: 날씨를 읽는 중엔 약하게, 못 쓰면 조금 덜 약하게 깐다.
    private var haloOpacity: Double {
        switch weather.state {
        case .ready: 0.22
        case .loading: 0.12
        case .denied, .failed: 0.16
        }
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

/// 카메라 배경: 잉크 위 halo(그날 기온 빛)와 우상단 빛샘. 뷰파인더 뒤에만 깔려 사진을 가리지 않는다.
private struct CameraAmbience: View {
    let glow: Color
    let haloOpacity: Double
    let reducesMotion: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack {
                TimelineView(.animation(minimumInterval: 1 / 15, paused: reducesMotion)) {
                    let time = $0.date.timeIntervalSinceReferenceDate
                    RadialGradient(
                        stops: [
                            .init(color: glow.opacity(haloOpacity), location: 0),
                            .init(color: glow.opacity(haloOpacity * 0.08 / 0.22), location: 0.45),
                            .init(color: .clear, location: 1),
                        ],
                        center: UnitPoint(x: 0.5, y: 0.72),
                        startRadius: 0, endRadius: width * 0.75
                    )
                    .opacity(reducesMotion
                             ? 1 : 0.925 + 0.075 * sin(2 * .pi * time / Motion.ambientPeriod))
                }
                RadialGradient(
                    stops: [
                        .init(color: Color.leakCore.opacity(0.16), location: 0),
                        .init(color: glow.opacity(0.06), location: 0.5),
                        .init(color: .clear, location: 1),
                    ],
                    center: UnitPoint(x: 1.1, y: -0.05),
                    startRadius: 0, endRadius: width * 0.8
                )
            }
            .animation(reducesMotion ? Motion.reduced : .easeInOut(duration: 0.8), value: glow)
        }
        .background(Color.ink)
        .allowsHitTesting(false)
    }
}

/// 셔터 순간(S1-a): 검정 0.04s 뒤 빛샘이 우상단에서 가운데로 쓸고 지나간다.
/// 동작 줄이기면 검정만 0.2s 에 걷힌다.
private struct ShutterLeak: View {
    let trigger: Int
    let glow: Color
    let reducesMotion: Bool

    private struct Frame {
        var black = 0.0
        var leak = 0.0
        var centerX = 1.05
        var centerY = -0.05
    }

    var body: some View {
        GeometryReader { proxy in
            let radius = max(proxy.size.width, proxy.size.height) * 0.9
            KeyframeAnimator(initialValue: Frame(), trigger: trigger) { frame in
                ZStack {
                    RadialGradient(
                        stops: [
                            .init(color: Color.leakCore.opacity(0.7), location: 0),
                            .init(color: glow.opacity(0.45), location: 0.35),
                            .init(color: Color.safelight.opacity(0.18), location: 0.7),
                            .init(color: .clear, location: 1),
                        ],
                        center: UnitPoint(x: frame.centerX, y: frame.centerY),
                        startRadius: 0, endRadius: radius
                    )
                    .blendMode(.screen)
                    .opacity(frame.leak)
                    Color.black.opacity(frame.black)
                }
            } keyframes: { _ in
                let rise = 0.12
                let fall = Motion.leak - rise
                KeyframeTrack(\.black) {
                    CubicKeyframe(1, duration: 0.04)
                    CubicKeyframe(0, duration: reducesMotion ? 0.2 : rise)
                }
                KeyframeTrack(\.leak) {
                    LinearKeyframe(0, duration: 0.04)
                    LinearKeyframe(reducesMotion ? 0 : 0.9, duration: rise, timingCurve: .easeOut)
                    LinearKeyframe(0, duration: fall, timingCurve: .easeIn)
                }
                KeyframeTrack(\.centerX) {
                    MoveKeyframe(1.05)
                    LinearKeyframe(1.05, duration: 0.04)
                    LinearKeyframe(0.6, duration: Motion.leak)
                }
                KeyframeTrack(\.centerY) {
                    MoveKeyframe(-0.05)
                    LinearKeyframe(-0.05, duration: 0.04)
                    LinearKeyframe(0.35, duration: Motion.leak)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 각인 미리보기 앞 기록 LED. 동작 줄이기면 켜진 채로 멈춘다.
private struct RecordingLED: View {
    let reducesMotion: Bool

    var body: some View {
        let dot = Circle()
            .fill(Color.amber)
            .frame(width: 5, height: 5)
        if reducesMotion {
            dot
        } else {
            dot.phaseAnimator([1.0, 0.45]) { content, opacity in
                content.opacity(opacity)
            } animation: { _ in
                .easeInOut(duration: 1.6)
            }
        }
    }
}
