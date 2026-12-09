//
//  FilmDial.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 뷰파인더 하단의 필름 다이얼. 선택한 프리셋만 이름을 보이는 유리 캡슐로 모핑한다.
struct FilmDial: View {
    // MARK: - Property

    @Binding var selection: FilmPreset
    let isCompact: Bool

    @Namespace private var namespace
    @State private var scrolledPreset: FilmPreset?
    @State private var dialWidth: CGFloat = 0
    @State private var isUserScrolling = false

    private var swatchSize: CGFloat { isCompact ? 20 : 24 }

    // MARK: - Body

    var body: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: isCompact ? 4 : 8) {
                // SE 폭(다이얼 약 234pt)에서 가장 긴 이름이 펼쳐져도 네 칩이 다 보이도록 compact 는 좁힌다.
                HStack(spacing: isCompact ? 4 : 8) {
                    ForEach(FilmPreset.allCases) { preset in
                        item(preset)
                            .id(preset)
                            .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                                content
                                    .scaleEffect(phase.isIdentity ? 1 : 0.8)
                                    .opacity(phase.isIdentity ? 1 : 0.5)
                            }
                    }
                }
                .scrollTargetLayout()
                .frame(minWidth: dialWidth)
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $scrolledPreset, anchor: .center)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { dialWidth = $0 }
        // 사용자가 직접 끌 때만 selection 에 반영한다. 레이아웃·앵커 보정으로 바뀐 값은 무시.
        .onScrollPhaseChange { _, phase in isUserScrolling = phase.isScrolling }
        .onChange(of: scrolledPreset) { _, preset in
            if isUserScrolling, let preset, preset != selection { selection = preset }
        }
        .onChange(of: selection, initial: true) { _, preset in
            if scrolledPreset != preset { scrolledPreset = preset }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    // MARK: - Function

    private func item(_ preset: FilmPreset) -> some View {
        let isSelected = preset == selection
        return Button {
            withAnimation(.bouncy(duration: 0.35)) {
                selection = preset
                scrolledPreset = preset
            }
        } label: {
            HStack(spacing: isCompact ? 6 : 8) {
                Circle()
                    .fill(LinearGradient(colors: preset.swatch, startPoint: .topLeading,
                                         endPoint: .bottomTrailing))
                    .frame(width: isSelected ? swatchSize : swatchSize - 4,
                           height: isSelected ? swatchSize : swatchSize - 4)
                if isSelected {
                    Text(preset.name)
                        .font(.system(size: isCompact ? 12 : 13, weight: .semibold))
                        .foregroundStyle(Color.paper)
                        .fixedSize()
                        .transition(.scale(scale: 0.6, anchor: .leading).combined(with: .opacity))
                }
            }
            .padding(isSelected ? (isCompact ? 5 : 7) : 0)
            .padding(.trailing, isSelected ? (isCompact ? 5 : 7) : 0)
            .frame(minWidth: isCompact ? 30 : 38, minHeight: isCompact ? 30 : 38)
            .contentShape(.rect.inset(by: isCompact ? -7 : -3))
        }
        .buttonStyle(.plain)
        .glassEffect(
            isSelected
                ? .regular.tint(Color.amber.opacity(0.25)).interactive()
                : .regular.interactive(),
            in: .capsule
        )
        .overlay {
            if isSelected { Capsule().strokeBorder(Color.amber, lineWidth: 1) }
        }
        .glassEffectID(preset, in: namespace)
        .accessibilityLabel(preset.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
