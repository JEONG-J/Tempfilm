//
//  ResultPreview.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 촬영 직후 프리뷰. 컷이 아래에서 기울어지며 올라오고, 사진 자리에서 상이 떠오른 뒤(인화 reveal)
/// 각인이 찍힌다. 드래그하면 기울기가 따라온다. 버튼은 reveal 을 기다리지 않는다.
struct ResultPreview: View {
    // MARK: - Property

    let shot: Shot
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ReducedMotion private var reducesMotion
    @AppStorage(StorageKey.autoSave) private var autoSave = true
    @AppStorage(StorageKey.stampsNeighborhood) private var stampsNeighborhood = true
    @State private var hasAppeared = false
    @State private var revealCount = 0
    @State private var isDeveloped = false
    @State private var drag = CGSize.zero
    @State private var isSaved = false
    @State private var isSaving = false
    @State private var saveError: String?

    private var glow: Color { .thermal(shot.info.temperatureC) }
    private var info: CutInfo { shot.info.showingNeighborhood(stampsNeighborhood) }

    // MARK: - Body

    var body: some View {
        ZStack {
            darkroomLight
                .ignoresSafeArea()
                .opacity(hasAppeared ? 1 : 0)

            VStack(spacing: Spacing.l) {
                header
                KeyframeAnimator(initialValue: DevelopState.developed, trigger: revealCount) {
                    CutView(fileURL: shot.fileURL, info: info, maxPixel: 1000, develop: $0)
                } keyframes: { _ in
                    revealKeyframes
                }
                .frame(maxWidth: 296)
                .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
                .rotationEffect(.degrees(3 + (reduceMotion ? 0 : drag.width / 30)))
                .offset(reduceMotion ? .zero : drag)
                .gesture(tiltDrag)
                .frame(maxHeight: .infinity)
                .padding(.horizontal, Spacing.xl)
                .modifier(TiltSlide(progress: hasAppeared || reduceMotion ? 0 : 1))
                .opacity(hasAppeared ? 1 : 0)
                buttons
                    .opacity(hasAppeared ? 1 : 0)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, Spacing.m)
        }
        .onAppear {
            let entrance: Animation = reduceMotion
                ? .easeOut(duration: 0.25) : .spring(duration: 0.6, bounce: 0.25)
            withAnimation(entrance) {
                hasAppeared = true
            }
            revealCount += 1
        }
        .task {
            if autoSave { await save(isAutomatic: true) }
        }
        .task {
            let reveal = reducesMotion ? 0.3 : Motion.develop
            try? await Task.sleep(for: .seconds(Constants.revealDelay + reveal))
            withAnimation(reducesMotion ? Motion.reduced : .easeInOut(duration: 0.3)) {
                isDeveloped = true
            }
        }
        .sensoryFeedback(.impact(weight: .medium, intensity: 0.7), trigger: isDeveloped) {
            _, developed in developed
        }
        .sensoryFeedback(.success, trigger: isSaved) { _, saved in saved }
        .sensoryFeedback(.error, trigger: saveError) { _, error in error != nil }
        .alert(
            "사진 앱에 저장하지 못했어요",
            isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    /// 불투명 잉크 판 위 방사 글로우. 머티리얼을 빼서 글래스 버튼 아래 반투명이 겹치지 않는다.
    private var darkroomLight: some View {
        GeometryReader { proxy in
            RadialGradient(
                stops: [
                    .init(color: glow.opacity(0.28), location: 0),
                    .init(color: Color.safelight.opacity(0.1), location: 0.5),
                    .init(color: .clear, location: 1),
                ],
                center: UnitPoint(x: 0.5, y: 0.42),
                startRadius: 0, endRadius: proxy.size.width * 0.9
            )
        }
        .background(Color.ink)
        .allowsHitTesting(false)
    }

    /// §6 S1-b 표. 등장 0.25s 뒤 시작하고, 끝나면 각인 띠가 0.6s 빛난다.
    /// 동작 줄이기면 덮개만 0.3s 에 걷히고 글로우는 없다.
    @KeyframesBuilder<DevelopState>
    private var revealKeyframes: some Keyframes<DevelopState> {
        let delay = Constants.revealDelay
        let reduces = reducesMotion
        KeyframeTrack(\.cover) {
            MoveKeyframe(1)
            LinearKeyframe(1, duration: delay)
            if reduces {
                LinearKeyframe(0, duration: 0.3, timingCurve: .easeInOut)
            } else {
                CubicKeyframe(0.45, duration: 0.6)
                CubicKeyframe(0.1, duration: 0.8)
                CubicKeyframe(0, duration: 0.4)
            }
        }
        KeyframeTrack(\.saturation) {
            MoveKeyframe(reduces ? 1 : 0)
            LinearKeyframe(reduces ? 1 : 0, duration: delay)
            CubicKeyframe(reduces ? 1 : 0.2, duration: 0.6)
            CubicKeyframe(reduces ? 1 : 0.9, duration: 0.8)
            CubicKeyframe(1, duration: 0.4)
        }
        KeyframeTrack(\.contrast) {
            MoveKeyframe(reduces ? 1 : 0.6)
            LinearKeyframe(reduces ? 1 : 0.6, duration: delay)
            CubicKeyframe(reduces ? 1 : 0.75, duration: 0.6)
            CubicKeyframe(reduces ? 1 : 0.95, duration: 0.8)
            CubicKeyframe(1, duration: 0.4)
        }
        KeyframeTrack(\.brightness) {
            MoveKeyframe(reduces ? 0 : -0.15)
            LinearKeyframe(reduces ? 0 : -0.15, duration: delay)
            CubicKeyframe(reduces ? 0 : -0.08, duration: 0.6)
            CubicKeyframe(reduces ? 0 : -0.02, duration: 0.8)
            CubicKeyframe(0, duration: 0.4)
        }
        KeyframeTrack(\.blur) {
            MoveKeyframe(reduces ? 0 : 4)
            LinearKeyframe(reduces ? 0 : 4, duration: delay)
            CubicKeyframe(reduces ? 0 : 2, duration: 0.6)
            CubicKeyframe(0, duration: 0.8)
        }
        KeyframeTrack(\.stampGlow) {
            MoveKeyframe(0)
            LinearKeyframe(0, duration: delay + Motion.develop)
            CubicKeyframe(reduces ? 0 : 1, duration: 0.3)
            CubicKeyframe(0, duration: 0.3)
        }
    }

    private var header: some View {
        VStack(spacing: 2) {
            Text(isDeveloped ? "현상 완료" : "현상하는 중")
                .font(.headline.bold())
                .contentTransition(.opacity)
            Text("\(shot.preset.name) · \(shot.frame.label)")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Color.paper)
    }

    private var buttons: some View {
        VStack(spacing: Spacing.m) {
            ShareLink(
                item: ExportedCut(fileURL: shot.fileURL, info: info, layout: .story),
                preview: SharePreview("온도필름 컷")
            ) {
                Label("스토리용 9:16으로 공유", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.ink)
            .glassEffect(.regular.tint(.amber).interactive(), in: .capsule)

            GlassEffectContainer(spacing: 0) {
                HStack(spacing: Spacing.s) {
                    Button {
                        Task { await save() }
                    } label: {
                        tileLabel(isSaved ? "저장됨" : "사진 앱에 저장",
                                  symbol: isSaved ? "checkmark" : "arrow.down.to.line")
                    }
                    .disabled(isSaved || isSaving)
                    .accessibilityLabel(isSaved ? "사진 앱에 저장됨" : "사진 앱에 저장")
                    .glassEffect(.regular.interactive(), in: .capsule)

                    ShareLink(
                        item: ExportedCut(
                            fileURL: shot.fileURL, info: info, layout: .original
                        ),
                        preview: SharePreview("온도필름 컷")
                    ) {
                        tileLabel("원본 공유", symbol: "photo")
                    }
                    .glassEffect(.regular.interactive(), in: .capsule)

                    Button(action: onClose) {
                        tileLabel("계속 찍기", symbol: "camera")
                    }
                    .glassEffect(.regular.interactive(), in: .capsule)
                }
                .foregroundStyle(Color.paper)
                .buttonStyle(.plain)
            }
        }
    }

    private func tileLabel(_ title: String, symbol: String) -> some View {
        VStack(spacing: Spacing.xs) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .frame(height: 20)
                .accessibilityHidden(true)
            Text(title)
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 56)
        .contentShape(.capsule)
    }

    private var tiltDrag: some Gesture {
        DragGesture()
            .onChanged {
                drag = CGSize(width: $0.translation.width / 3, height: $0.translation.height / 3)
            }
            .onEnded { _ in
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { drag = .zero }
            }
    }

    // MARK: - Function

    private func save(isAutomatic: Bool = false) async {
        isSaving = true
        defer { isSaving = false }
        do {
            let data = try await FilmRenderer.export(
                fileURL: shot.fileURL, info: info, layout: .original
            )
            try await PhotoLibrary.save(data)
            isSaved = true
        } catch PhotoLibrary.SaveError.denied {
            // 자동 저장은 컷마다 돌므로 거부 알림을 반복하지 않는다. 설정 footer 가 알려 준다.
            guard !isAutomatic else { return }
            saveError = "설정 앱에서 사진 추가를 허용해 주세요. 컷은 현상소에 남아 있어요."
        } catch {
            saveError = "잠시 뒤 다시 시도해 주세요. 컷은 현상소에 남아 있어요."
        }
    }
}

fileprivate enum Constants {
    /// 컷이 올라오기 시작하고 인화가 시작되기까지(s)
    static let revealDelay: TimeInterval = 0.25
}

/// 아래에서 올라오며 기울어진 상태 → 제자리
private struct TiltSlide: ViewModifier {
    let progress: Double

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(12 * progress))
            .offset(y: 700 * progress)
    }
}
