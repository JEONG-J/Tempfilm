//
//  FamilyHeader.swift
//  TempFilm
//
//  Created by euijjang97 on 12/9/26.
//

import SwiftUI

/// 필름 계열 머리글(심벌 · 이름 · "오늘" 태그). 필름 시트와 필름 랩이 같이 쓴다.
struct FamilyHeader: View {
    // MARK: - Property

    let family: FilmFamily
    var isToday = false
    /// 메시 배경 위에서는 글자 대비를 위해 캡슐 판을 깐다.
    var onMesh = false

    private var symbol: String {
        switch family {
        case .daylight: "sun.max"
        case .overcast: "cloud.rain"
        case .night: "moon.stars"
        }
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: symbol)
                .font(.system(size: Constants.symbolSize, weight: .semibold))
                .foregroundStyle(isToday ? Color.amber : .textSecondary)
            Text(family.label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.paper)
            if isToday {
                Text("오늘")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.amber)
                    .padding(.horizontal, Spacing.s)
                    .padding(.vertical, Constants.tagVertical)
                    .background(Color.amber.opacity(0.18), in: .capsule)
            }
        }
        .padding(.horizontal, onMesh ? Spacing.m : 0)
        .padding(.vertical, onMesh ? Constants.meshVertical : 0)
        .background {
            if onMesh { Capsule().fill(Color.surfaceCellOnMesh) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isToday ? "\(family.label), 오늘 날씨" : family.label)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Constants

private extension FamilyHeader {
    enum Constants {
        static let symbolSize: CGFloat = 13
        static let tagVertical: CGFloat = 2
        static let meshVertical: CGFloat = 6
    }
}
