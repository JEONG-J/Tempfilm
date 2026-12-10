//
//  GlassSegmentedPicker.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 유리 썸(thumb)이 `glassEffectID` 로 모핑하며 옮겨 가는 세그먼트 선택기
struct GlassSegmentedPicker<Value: Hashable>: View {
    // MARK: - Property

    let options: [Value]
    @Binding var selection: Value
    let title: (Value) -> String
    /// VoiceOver 가 읽을 이름. 없으면 `title` 을 읽는다.
    var accessibilityTitle: ((Value) -> String)?
    var height: CGFloat = 36
    /// 밝은 메시 위에서는 `glassTintInk` 로 바꿔 비선택 라벨 대비를 지킨다.
    var trackFill = Color.glassFill

    @Namespace private var namespace

    // MARK: - Body

    var body: some View {
        GlassEffectContainer {
            EqualWidthRow {
                ForEach(options, id: \.self) { option in
                    segment(option)
                }
            }
            .padding(4)
            .background(trackFill, in: .capsule)
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    // MARK: - Function

    private func segment(_ option: Value) -> some View {
        let isSelected = option == selection
        return Button {
            withAnimation(.snappy) { selection = option }
        } label: {
            Text(title(option))
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.paper)
                .padding(.horizontal, Spacing.s)
                .frame(maxWidth: .infinity, minHeight: height)
                .contentShape(.capsule.inset(by: -4))
                // 유리를 라벨 자신에 걸어야 글자가 유리 위에 그려진다(배경에 두면 유리가 글자를 덮는다).
                .glassEffect(
                    isSelected ? .regular.tint(.white.opacity(0.12)).interactive() : .identity,
                    in: .capsule
                )
                .glassEffectID(isSelected ? "thumb" : String(describing: option), in: namespace)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityTitle?(option) ?? title(option))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 칸 너비를 똑같이 나누는 가로 배치. 이상적 너비를 "가장 긴 칸 × 칸 수"로 알려 줘서
/// `ViewThatFits` 가 글자가 쪼개지기 전에 다른 배치로 넘어갈 수 있게 한다.
private struct EqualWidthRow: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let count = CGFloat(subviews.count)
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? widest * count
        let cell = ProposedViewSize(width: width / count, height: nil)
        let height = subviews.map { $0.sizeThatFits(cell).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(
        in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) {
        let width = bounds.width / CGFloat(subviews.count)
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX + width * CGFloat(index), y: bounds.minY),
                proposal: ProposedViewSize(width: width, height: bounds.height)
            )
        }
    }
}
