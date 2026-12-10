//
//  FocusSquare.swift
//  TempFilm
//
//  Created by euijjang97 on 12/10/26.
//

import SwiftUI

/// 탭한 초점 위치 표시. 부모가 위치와 사라지는 시점을 정한다.
struct FocusSquare: View {
    // MARK: - Property

    let reducesMotion: Bool

    @State private var isSettled = false

    // MARK: - Body

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.cut)
            .strokeBorder(Color.amber, lineWidth: 1.5)
            .frame(width: Constants.side, height: Constants.side)
            .scaleEffect(reducesMotion || isSettled ? 1 : Constants.startScale)
            .opacity(isSettled ? 1 : 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(reducesMotion ? Motion.reduced : .snappy) { isSettled = true }
            }
    }
}

fileprivate enum Constants {
    static let side: CGFloat = 72
    static let startScale: CGFloat = 1.25
}
