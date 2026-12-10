//
//  CameraScreen.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

/// 카메라 탭: 뷰파인더 · 각인 줄 · 촬영 행. 컨트롤은 촬영 행에만 둔다.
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
    @AppStorage(StorageKey.hasStarted) private var hasStarted = false
    @AppStorage(StorageKey.coachStep) private var coachStep = CoachStep.stamp
    @AppStorage(StorageKey.stampsNeighborhood) private var stampsNeighborhood = true

    @Query(Self.latestDescriptor) private var latestShots: [Shot]

    @State private var shutterCount = 0
    @State private var isCompact = false
    @State private var focusMark: CGPoint?
    /// 같은 자리를 다시 탭해도 초점 사각형 애니메이션을 처음부터 다시 돌린다.
    @State private var focusTaps = 0
    @State private var viewfinderSize = CGSize.zero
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
            // 뷰파인더와 각인 줄은 한 덩어리로 위에 붙이고, 남는 세로는 촬영 행 위로 보낸다.
            VStack(spacing: Spacing.s) {
                viewfinder
                StampLine(info: currentInfo.showingNeighborhood(stampsNeighborhood))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
        .toolbar(.hidden, for: .navigationBar)
        // 시작 카드를 지나기 전에는 카메라 권한을 묻지 않는다.
        .task(id: hasStarted) {
            guard hasStarted else { return }
            await camera.start()
            #if DEBUG
            if let zoom = DebugLaunch.zoom { await camera.setZoom(zoom) }
            #endif
        }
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
                    .onTapGesture(coordinateSpace: .local) { focus(at: $0) }
            }
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: {
            viewfinderSize = $0
            #if DEBUG
            if DebugLaunch.showsFocus {
                focusMark = CGPoint(x: $0.width / 2, y: $0.height / 2)
            }
            #endif
        }
        // 빛샘은 컨트롤 아래에 깔아야 지나가는 동안에도 컨트롤 글자 대비가 남는다.
        .overlay {
            ShutterLeak(trigger: shutterCount, glow: glow, reducesMotion: reducesMotion)
        }
        .overlay { focusOverlay }
        .overlay(alignment: .bottom) { bottomOverlay }
        .clipShape(.rect(cornerRadius: Radius.card))
        // 그림자를 프리뷰(MTKView)에 직접 걸면 매 프레임 오프스크린 렌더링이 생겨 정적 판에 건다.
        .background {
            RoundedRectangle(cornerRadius: Radius.card)
                .fill(Color.ink)
                .shadow(color: glow.opacity(0.3), radius: isCompact ? 20 : 28)
        }
        .aspectRatio(ratio.value, contentMode: .fit)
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

    // MARK: - Coach

    private var coachMessage: String? {
        guard hasStarted, developedShot == nil else { return nil }
        switch coachStep {
        case .stamp:
            return camera.status == .running ? "셔터를 누르면 아래 한 줄이 사진에 새겨져요" : nil
        case .film:
            guard !latestShots.isEmpty, !camera.isDeveloping else { return nil }
            return "필름을 갈아 끼우면 색이 달라져요\n맨 아래 필름 이름을 눌러 보세요"
        case .done:
            return nil
        }
    }

    /// 뷰파인더 안 아래쪽. 말풍선과 줌 캡슐이 같은 자리를 번갈아 쓴다.
    /// 말풍선 꼬리 끝이 뷰파인더 아래 가장자리에서 `Spacing.m` 위에 온다.
    private var bottomOverlay: some View {
        ZStack {
            if let message = coachMessage {
                CoachBubble(text: message) { advanceCoach() }
                    .padding(.horizontal, Spacing.m)
                    .padding(.bottom, Spacing.m)
                    .id(coachStep)
                    .transition(reducesMotion
                        ? .opacity : .opacity.combined(with: .offset(y: Constants.coachRise)))
            } else if camera.status == .running && camera.zoomLevels.count > 1 {
                zoomCapsule
                    .padding(.bottom, Spacing.m)
                    .transition(.opacity)
            }
        }
        .animation(reducesMotion ? Motion.reduced : .snappy, value: coachMessage)
    }

    private var zoomCapsule: some View {
        GlassSegmentedPicker(
            options: camera.zoomLevels,
            selection: Binding(
                get: { camera.zoom },
                set: { level in Task { await camera.setZoom(level) } }
            ),
            title: \.label,
            accessibilityTitle: \.accessibilityLabel
        )
        .fixedSize()
    }

    // MARK: - Focus

    private var focusOverlay: some View {
        ZStack {
            if let focusMark {
                FocusSquare(reducesMotion: reducesMotion)
                    .id(focusTaps)
                    .position(focusMark)
                    .transition(.opacity)
            }
        }
        .task(id: focusTaps) {
            #if DEBUG
            if DebugLaunch.showsFocus { return }
            #endif
            guard focusMark != nil else { return }
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) { focusMark = nil }
        }
    }

    private func focus(at point: CGPoint) {
        guard camera.status == .running else { return }
        focusMark = point
        focusTaps += 1
        let size = viewfinderSize
        Task { await camera.focus(at: point, in: size) }
    }

    // MARK: - Capture row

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
                optionsMenu(side: side)
                    .frame(width: slot)
            }
            .padding(.horizontal, isCompact ? 10 : 6)
        }
        .frame(height: shutter + 4)
    }

    /// 프레임 · 비율 · 플래시 · 설정을 모은 메뉴. 플래시가 켜져 있으면 번개 배지가 붙는다.
    private func optionsMenu(side: CGFloat) -> some View {
        Menu {
            Section("프레임") {
                Picker("프레임", selection: $frame) {
                    ForEach(FrameStyle.allCases) { style in
                        Label(style.label, systemImage: style.symbol).tag(style)
                    }
                }
                .pickerStyle(.inline)
            }
            Section("비율") {
                Picker("비율", selection: $ratio) {
                    ForEach(AspectRatio.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .pickerStyle(.inline)
            }
            Toggle(
                "플래시", systemImage: camera.isFlashOn ? "bolt.fill" : "bolt.slash",
                isOn: Bindable(camera).isFlashOn
            )
            Button("설정", systemImage: "gearshape") { isSettingsPresented = true }
        } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color.paper)
                .frame(width: side, height: side)
        }
        .menuOrder(.fixed)
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .overlay {
            if camera.isFlashOn {
                flashBadge
                    .offset(x: Constants.badgeOffset, y: -Constants.badgeOffset)
                    .transition(reducesMotion
                        ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .animation(reducesMotion ? Motion.reduced : .snappy, value: camera.isFlashOn)
        .accessibilityLabel("촬영 옵션")
        .accessibilityValue(camera.isFlashOn ? "플래시 켜짐" : "")
    }

    /// 켜짐을 색만이 아니라 모양(번개 원)으로도 알린다. 표시 전용.
    private var flashBadge: some View {
        Image(systemName: "bolt.fill")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(Color.ink)
            .frame(width: Constants.badgeSize, height: Constants.badgeSize)
            .background(Color.amber, in: .circle)
            .padding(Constants.badgeBorder)
            .background(Color.ink, in: .circle)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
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
        if coachStep == .stamp { coachStep = .film }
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

    private func advanceCoach() {
        coachStep = coachStep == .stamp ? .film : .done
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

private extension CameraScreen {
    enum Constants {
        static let badgeSize: CGFloat = 18
        static let badgeBorder: CGFloat = 2
        /// 옵션 버튼 중심에서 우상단 45° 지점
        static let badgeOffset: CGFloat = 17
        static let coachRise: CGFloat = 4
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
