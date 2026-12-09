//
//  EquipCapsule.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// "장착" / "장착됨" 캡슐. 필름 랩·교체 시트·카메라 제안 칩의 버튼 라벨로 쓴다.
struct EquipCapsule: View {
    var isEquipped = false

    var body: some View {
        HStack(spacing: Spacing.xs) {
            if isEquipped { Image(systemName: "checkmark") }
            Text(isEquipped ? "장착됨" : "장착")
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(isEquipped ? Color.ink : .paper)
        .padding(.vertical, 7)
        .padding(.horizontal, Spacing.m)
        .background(isEquipped ? Color.amber : .glassFillStrong, in: .capsule)
        .fixedSize()
        .contentShape(.rect.inset(by: -7))
    }
}
