//
//  WeatherBadge.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 카메라 툴바의 위치·날씨 배지. 날씨를 못 쓰면 무드 태그를 고르는 메뉴가 된다.
struct WeatherBadge: View {
    // MARK: - Property

    let openSettings: () -> Void

    @Environment(LocationWeatherService.self) private var weather
    @Environment(\.openURL) private var openURL
    @AppStorage(StorageKey.moodTag) private var moodTag = MoodTag.sunny

    // MARK: - Body

    var body: some View {
        switch weather.state {
        case .ready(let snapshot):
            Button(action: openSettings) {
                label(symbol: snapshot.symbol, text: badgeText(snapshot))
            }
            .accessibilityHint("설정에서 위치·날씨를 확인해요")
        case .loading:
            label(symbol: "location", text: "날씨 읽는 중")
        case .denied, .failed:
            Menu {
                Section {
                    Picker("무드", selection: $moodTag) {
                        ForEach(MoodTag.allCases) { tag in
                            Label(tag.label, systemImage: tag.symbol).tag(tag)
                        }
                    }
                    .pickerStyle(.inline)
                } header: {
                    Text(menuHeader)
                }
                Button("위치 권한 설정 열기", systemImage: "gear") {
                    openURL(URL(string: UIApplication.openSettingsURLString)!)
                }
            } label: {
                label(symbol: "location.slash", text: "\(unavailableTitle) · \(moodTag.label)")
            }
        }
    }

    // MARK: - Function

    private var unavailableTitle: String {
        weather.state == .denied ? "위치 꺼짐" : "날씨 없음"
    }

    private var menuHeader: String {
        let reason = weather.state == .denied ? "위치를 쓸 수 없어요" : "날씨를 불러오지 못했어요"
        return "\(reason)\n스탬프에 남길 무드를 골라 주세요"
    }

    /// "창천동 · 12°C 맑음"
    private func badgeText(_ snapshot: WeatherSnapshot) -> String {
        let temperature = CutInfo.temperatureText(snapshot.temperatureC)
        let reading = "\(temperature) \(snapshot.condition.label)"
        return snapshot.neighborhood.map { "\($0) · \(reading)" } ?? reading
    }

    private func label(symbol: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.amber)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.paper)
                .fixedSize()
        }
        .padding(.horizontal, 6)
    }
}
