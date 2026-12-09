//
//  StampLine.swift
//  TempFilm
//
//  Created by euijjang97 on 12/9/26.
//

import SwiftUI

/// 뷰파인더 아래 각인 줄. 카메라 화면의 유일한 날씨 표시이자 "찍으면 이렇게 새겨진다"는 예고.
/// 날씨를 읽었으면 표시 전용이고, 못 읽었을 때만 무드 태그를 고르는 메뉴가 된다.
struct StampLine: View {
    // MARK: - Property

    let info: CutInfo

    @Environment(LocationWeatherService.self) private var weather
    @Environment(\.openURL) private var openURL
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny
    @ReducedMotion private var reducesMotion

    // MARK: - Body

    var body: some View {
        Group {
            switch weather.state {
            case .ready:
                reading(isLoading: false)
            case .loading:
                reading(isLoading: true)
            case .denied, .failed:
                moodMenu
            }
        }
        .frame(maxWidth: .infinity, minHeight: Constants.height)
    }

    // MARK: - Reading

    private func reading(isLoading: Bool) -> some View {
        let hero = Text(info.stampHero ?? "")
            .font(info.hasTemperature
                  ? .stamp(15, weight: .semibold) : .system(size: 14, weight: .semibold))
            .temperatureReading(info.hasTemperature ? info.temperatureC : nil)
        let loading = Text("날씨 읽는 중")
            .font(.caption)
            .foregroundStyle(Color.textSecondary)
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            RecordingLED(reducesMotion: reducesMotion)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                    hero
                    Text(info.stampDetailLines.joined(separator: " · "))
                        .font(.stamp(12))
                        .foregroundStyle(Color.amber)
                    if isLoading { loading }
                }
                .fixedSize()
                VStack(spacing: 2) {
                    hero
                    Text(info.stampDetailLines.joined(separator: "\n"))
                        .font(.stamp(12))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.amber)
                    if isLoading { loading }
                }
            }
        }
        .foregroundStyle(Color.amber)
        .padding(.vertical, Constants.verticalPadding)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "각인 미리보기 \(info.stampLine)" + (isLoading ? ", 날씨 읽는 중" : "")
        )
    }

    // MARK: - Mood menu

    private var moodMenu: some View {
        let isDenied = weather.state == .denied
        return Menu {
            Section {
                Picker("무드", selection: $moodTag) {
                    ForEach(MoodTag.allCases) { tag in
                        Label(tag.label, systemImage: tag.symbol).tag(tag)
                    }
                }
                .pickerStyle(.inline)
            } header: {
                Text(menuHeader(isDenied: isDenied))
            }
            if isDenied {
                Button("위치 권한 설정 열기", systemImage: "gear") {
                    openURL(URL(string: UIApplication.openSettingsURLString)!)
                }
            } else {
                Button("날씨 다시 읽기", systemImage: "arrow.clockwise") {
                    Task { await weather.refresh(force: true) }
                }
            }
        } label: {
            HStack(spacing: Spacing.s) {
                Image(systemName: isDenied ? "location.slash" : "exclamationmark.circle")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
                Text(moodTag.label)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.amber)
                Text(info.stampDetailLines.joined(separator: " · "))
                    .font(.stamp(12))
                    .foregroundStyle(Color.amber)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Constants.verticalPadding)
            .background(Color.glassFill, in: .capsule)
            .contentShape(.rect.inset(by: -Constants.touchInset))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("각인 무드 \(moodTag.label), \(isDenied ? "위치 꺼짐" : "날씨 없음")")
        .accessibilityHint("눌러서 무드를 바꿔요")
    }

    // MARK: - Function

    private func menuHeader(isDenied: Bool) -> String {
        let reason = isDenied ? "위치를 쓸 수 없어요" : "날씨를 불러오지 못했어요"
        return "\(reason)\n사진에 새길 무드를 골라 주세요"
    }
}

private extension StampLine {
    enum Constants {
        /// 한 줄일 때 모든 날씨 상태에서 같은 높이(글자 18 + 위아래 6). 상태가 바뀌어도 뷰파인더가 튀지 않는다.
        static let height: CGFloat = 30
        static let verticalPadding: CGFloat = 6
        /// 캡슐 30 + 위아래 7 = 터치 44
        static let touchInset: CGFloat = 7
    }
}

/// 각인 줄 앞 기록 LED. 동작 줄이기면 켜진 채로 멈춘다.
private struct RecordingLED: View {
    let reducesMotion: Bool

    var body: some View {
        let dot = Circle()
            .fill(Color.amber)
            .frame(width: 5, height: 5)
        if reducesMotion {
            dot
        } else {
            dot.phaseAnimator([1.0, 0.45]) { content, opacity in
                content.opacity(opacity)
            } animation: { _ in
                .easeInOut(duration: 1.6)
            }
        }
    }
}
