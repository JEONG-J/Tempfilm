//
//  ResultPreview.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 촬영 직후 현상 완료 프리뷰. 컷이 아래에서 기울어지며 올라오고, 드래그하면 기울기가 따라온다.
struct ResultPreview: View {
    // MARK: - Property

    let shot: Shot
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(StorageKey.autoSave) private var autoSave = false
    @State private var hasAppeared = false
    @State private var drag = CGSize.zero
    @State private var isSaved = false
    @State private var isSaving = false
    @State private var saveError: String?

    // MARK: - Body

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Color.ink.opacity(0.7))
                .ignoresSafeArea()
                .opacity(hasAppeared ? 1 : 0)

            VStack(spacing: Spacing.l) {
                header
                CutView(fileURL: shot.fileURL, info: shot.info, maxPixel: 1000)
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
        }
        .task {
            if autoSave { await save() }
        }
        .alert(
            "사진 앱에 저장하지 못했어요",
            isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    private var header: some View {
        VStack(spacing: 2) {
            Text("현상 완료")
                .font(.headline.bold())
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
                item: ExportedCut(fileURL: shot.fileURL, info: shot.info, layout: .story),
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
                            fileURL: shot.fileURL, info: shot.info, layout: .original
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

    private func save() async {
        isSaving = true
        defer { isSaving = false }
        do {
            let data = try await FilmRenderer.export(
                fileURL: shot.fileURL, info: shot.info, layout: .original
            )
            try await PhotoLibrary.save(data)
            isSaved = true
        } catch PhotoLibrary.SaveError.denied {
            saveError = "설정 앱에서 사진 추가를 허용해 주세요. 컷은 현상소에 남아 있어요."
        } catch {
            saveError = "잠시 뒤 다시 시도해 주세요. 컷은 현상소에 남아 있어요."
        }
    }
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
