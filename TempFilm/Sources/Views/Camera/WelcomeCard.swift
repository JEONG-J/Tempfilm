//
//  WelcomeCard.swift
//  TempFilm
//
//  Created by euijjang97 on 12/9/26.
//

import SwiftUI

/// 권한을 묻기 전에 앱이 무엇을 하는지 알려 주는 시작 카드. 저장 상태는 부모가 정한다.
struct WelcomeCard: View {
    // MARK: - Property

    let onStart: () async -> Void
    @State private var isStarting = false

    private static let sample = CutInfo(
        createdAt: .now, preset: .warmDaylight, frame: .polaroid,
        neighborhood: "우리 동네", temperatureC: 12, condition: .clear
    )

    private static let sampleURL =
        Bundle.main.url(forResource: "SampleScene", withExtension: "jpg")

    // MARK: - Body

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    if let url = Self.sampleURL {
                        CutView(fileURL: url, info: Self.sample)
                            .containerRelativeFrame(.horizontal) { width, _ in
                                width < Constants.wideScreen ? 160 : 200
                            }
                            .rotationEffect(.degrees(-3))
                            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
                            .padding(.bottom, Spacing.xl)
                            .accessibilityHidden(true)
                    }
                    Text(Constants.title)
                        .font(.title2.bold())
                        .foregroundStyle(Color.paper)
                        .padding(.bottom, Spacing.m)
                    Text(Constants.body)
                        .font(.body)
                        .foregroundStyle(Color.textSecondary)
                        .padding(.bottom, Spacing.l)
                    Text(Constants.note)
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.xl)
                .padding(.vertical, Spacing.l)
                .frame(maxWidth: .infinity)
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { startButton }
        .background(darkroomLight.ignoresSafeArea())
        .accessibilityElement(children: .contain)
    }

    private var startButton: some View {
        Button {
            guard !isStarting else { return }
            isStarting = true
            Task {
                await onStart()
                isStarting = false
            }
        } label: {
            HStack(spacing: Spacing.s) {
                if isStarting { ProgressView().tint(Color.ink) }
                Text(isStarting ? Constants.starting : Constants.button)
            }
            .font(.headline)
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(.amber).interactive(), in: .capsule)
        .disabled(isStarting)
        .padding(.horizontal, Spacing.xl)
        .padding(.bottom, Spacing.l)
    }

    /// 불투명 잉크 판 위 방사 글로우. 기온을 아직 모르므로 amber.
    private var darkroomLight: some View {
        GeometryReader { proxy in
            RadialGradient(
                stops: [
                    .init(color: Color.thermal(nil).opacity(0.28), location: 0),
                    .init(color: Color.safelight.opacity(0.1), location: 0.5),
                    .init(color: .clear, location: 1),
                ],
                center: UnitPoint(x: 0.5, y: 0.42),
                startRadius: 0, endRadius: proxy.size.width * 0.9
            )
        }
        .background(Color.ink)
    }
}

// MARK: - Constants

fileprivate enum Constants {
    static let title = "찍는 순간의 온도를\n사진에 새겨요"
    static let body = "셔터를 누르면 지금 있는 동네와 기온,\n날씨가 사진 아래에 한 줄로 남아요."
    static let note =
        "위치는 동네 이름과 날씨를 읽는 데만 써요.\n허용하지 않아도 날씨 무드를 골라 찍을 수 있어요."
    static let button = "시작하기"
    static let starting = "준비하는 중"
    static let wideScreen: CGFloat = 390
}

#Preview("SE 폭") {
    WelcomeCard { try? await Task.sleep(for: .seconds(1)) }
        .frame(width: 375, height: 667)
}
