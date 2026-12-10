//
//  CutDetailScreen.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

/// 컷 상세: 큰 컷, 프레임 전환, 한 줄 메모, 공유·저장·삭제
struct CutDetailScreen: View {
    // MARK: - Property

    @Bindable var shot: Shot

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage(StorageKey.stampsNeighborhood) private var stampsNeighborhood = true
    @State private var isDeleteConfirming = false
    @State private var isSaving = false
    @State private var alertMessage: (title: String, message: String)?
    @State private var saveFeedback: SensoryFeedback?

    private var title: String {
        let day = CutInfo.dayTitle(shot.createdAt)
        guard stampsNeighborhood else { return day }
        return shot.neighborhood.map { "\(day) · \($0)" } ?? day
    }

    private var info: CutInfo { shot.info.showingNeighborhood(stampsNeighborhood) }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                CutView(fileURL: shot.fileURL, info: info, maxPixel: 1000)
                    .frame(maxWidth: 272)
                    .shadow(color: .black.opacity(0.4), radius: 20, y: 10)
                    .rotationEffect(.degrees(-1.5))
                    .padding(.vertical, Spacing.m)
                    .animation(.snappy, value: shot.frame)

                GlassSegmentedPicker(
                    options: FrameStyle.allCases, selection: $shot.frame, title: \.label,
                    trackFill: .glassTintInk
                )

                memoField
                shareRow
                saveButton
            }
            .padding(.horizontal, 20)
            .padding(.bottom, Spacing.xl)
        }
        .scrollDismissesKeyboard(.interactively)
        .debugScrollAnchor()
        .background { MeshBackground(mood: shot.info.mood) }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.paper)
                    .multilineTextAlignment(.center)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("삭제", systemImage: "trash", role: .destructive) {
                    isDeleteConfirming = true
                }
            }
        }
        .sensoryFeedback(trigger: saveFeedback) { _, feedback in feedback }
        .confirmationDialog(
            "이 컷을 지울까요?", isPresented: $isDeleteConfirming, titleVisibility: .visible
        ) {
            Button("컷 삭제", role: .destructive, action: delete)
        } message: {
            Text("현상소에서 지워요. 사진 앱에 저장한 사진은 그대로 남아요.")
        }
        .alert(
            alertMessage?.title ?? "",
            isPresented: Binding(
                get: { alertMessage != nil },
                set: {
                    if !$0 {
                        alertMessage = nil
                        saveFeedback = nil
                    }
                }
            )
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(alertMessage?.message ?? "")
        }
    }

    private var memoField: some View {
        HStack(spacing: 10) {
            Image(systemName: "pencil.line")
                .font(.system(size: 16))
                .foregroundStyle(Color.textSecondary)
            TextField("한 줄 메모", text: $shot.memo)
                .font(.system(size: 15))
                .submitLabel(.done)
        }
        .padding(.vertical, 13)
        .padding(.horizontal, Spacing.l)
        .glassEffect(.regular.tint(.glassTintInk), in: .rect(cornerRadius: Radius.field))
    }

    private var shareRow: some View {
        GlassEffectContainer {
            HStack(spacing: Spacing.m) {
                shareLink("스토리 9:16", symbol: "rectangle.portrait", layout: .story)
                shareLink("피드 4:5", symbol: "square", layout: .feed)
            }
        }
    }

    private var saveButton: some View {
        Button {
            Task { await save() }
        } label: {
            Label("사진 앱에 저장", systemImage: "arrow.down.to.line")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .tint(.amber)
        .foregroundStyle(Color.ink)
        .disabled(isSaving)
    }

    // MARK: - Function

    private func shareLink(
        _ title: String, symbol: String, layout: FilmRenderer.ExportLayout
    ) -> some View {
        ShareLink(
            item: ExportedCut(fileURL: shot.fileURL, info: info, layout: layout),
            preview: SharePreview(title)
        ) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Color.paper)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }
        do {
            let data = try await FilmRenderer.export(
                fileURL: shot.fileURL, info: info, layout: .original
            )
            try await PhotoLibrary.save(data)
            alertMessage = ("사진 앱에 저장했어요", "\(shot.frame.label) 프레임으로 저장했어요.")
            saveFeedback = .success
        } catch PhotoLibrary.SaveError.denied {
            alertMessage = ("사진 앱에 저장하지 못했어요", "설정 앱에서 사진 추가를 허용해 주세요.")
            saveFeedback = .error
        } catch {
            alertMessage = ("사진 앱에 저장하지 못했어요", "잠시 뒤 다시 시도해 주세요.")
            saveFeedback = .error
        }
    }

    private func delete() {
        shot.deleteFile()
        modelContext.delete(shot)
        dismiss()
    }
}
