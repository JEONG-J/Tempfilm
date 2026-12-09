//
//  CoachBubble.swift
//  TempFilm
//
//  Created by euijjang97 on 12/9/26.
//

import SwiftUI

/// 첫 사용자 안내 말풍선이 다음에 보일 단계.
enum CoachStep: String {
    case stamp
    case film
    case done
}

/// 한 번에 하나만 보이는 안내 말풍선. 놓일 자리는 부모가 정한다. 누르면 닫는다.
/// 꼬리는 아래 가운데에서 가리키는 곳(각인 줄·필름 바)을 향한다.
struct CoachBubble: View {
    // MARK: - Property

    let text: String
    let onDismiss: () -> Void

    // MARK: - Body

    var body: some View {
        Button(action: onDismiss) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: Spacing.s) {
                    Text(text)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.paper)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.textSecondary)
                        .accessibilityHidden(true)
                }
                .padding(Spacing.m)
                .background(Color.surfaceSheet, in: .rect(cornerRadius: Radius.field))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.field)
                        .strokeBorder(Color.hairline)
                }
                BubbleTail()
                    .fill(Color.surfaceSheet)
                    .frame(width: Constants.tailWidth, height: Constants.tailHeight)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .accessibilityHint("안내, 닫기")
    }
}

private extension CoachBubble {
    enum Constants {
        static let tailWidth: CGFloat = 12
        static let tailHeight: CGFloat = 6
    }
}

/// 아래를 향한 삼각형
private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

#Preview("SE 폭") {
    ZStack {
        Color.ink.ignoresSafeArea()
        VStack(spacing: Spacing.l) {
            CoachBubble(text: "셔터를 누르면 아래 한 줄이 사진에 새겨져요") {}
            CoachBubble(
                text: "필름을 갈아 끼우면 색이 달라져요\n맨 아래 필름 이름을 눌러 보세요"
            ) {}
        }
        .padding(.horizontal, Spacing.xl + Spacing.m)
    }
    .frame(width: 375, height: 300)
}
