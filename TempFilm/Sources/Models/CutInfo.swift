//
//  CutInfo.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import Foundation

/// 컷 하나를 그리는 데 필요한 값. `Shot` 과 갓 현상한 컷이 같이 쓴다.
struct CutInfo: Equatable, Sendable {
    var createdAt: Date
    var preset: FilmPreset
    var frame: FrameStyle
    var memo = ""
    var neighborhood: String?
    var temperatureC: Double?
    var condition: SkyCondition?
    var moodTag: MoodTag?

    // MARK: - Stamp

    /// 각인에 기온이 있는지. 기온과 날씨 상태가 둘 다 있어야 날씨 각인이다.
    var hasTemperature: Bool { temperatureC != nil && condition != nil }

    /// 크게 새기는 값: 기온, 날씨가 없으면 무드 태그.
    var stampHero: String? {
        if hasTemperature, let temperatureC { return Self.temperatureText(temperatureC) }
        return moodTag?.label
    }

    /// 작게 새기는 줄. "·" 만 넘어가는 줄바꿈이 없도록 처음부터 나눠 둔다.
    var stampDetailLines: [String] {
        let date = createdAt.formatted(Self.stampDate)
        guard hasTemperature, let condition else { return [date] }
        guard let neighborhood else { return [condition.label, date] }
        return [neighborhood, "\(condition.label) · \(date)"]
    }

    /// "12°C · 창천동 · 맑음 · 2026.12.07"
    var stampLine: String {
        ([stampHero].compactMap(\.self) + stampDetailLines).joined(separator: " · ")
    }

    /// 날씨 무드. 날씨가 없으면 무드 태그를 따른다.
    var mood: WeatherMood { condition?.mood ?? moodTag?.mood ?? .clear }

    // MARK: - Function

    /// 설정에서 동네 각인을 끈 경우 동네를 지운 사본. 저장된 값은 건드리지 않는다.
    func showingNeighborhood(_ isShown: Bool) -> CutInfo {
        guard !isShown else { return self }
        var info = self
        info.neighborhood = nil
        return info
    }

    /// 앱 문구가 한국어뿐이라 날짜·시각도 기기 지역과 관계없이 한국어로 쓴다.
    static let korean = Locale(identifier: "ko_KR")

    /// "12월 7일"
    static func dayTitle(_ date: Date) -> String {
        date.formatted(.dateTime.month(.wide).day().locale(korean))
    }

    static func temperatureText(_ celsius: Double) -> String {
        "\(Int(celsius.rounded()))°C"
    }

    private static let stampDate = Date.VerbatimFormatStyle(
        format: "\(year: .defaultDigits).\(month: .twoDigits).\(day: .twoDigits)",
        locale: nil,
        timeZone: .current,
        calendar: Calendar(identifier: .gregorian)
    )
}

extension CutInfo {
    /// 지금 찍는 컷. 날씨가 없으면 무드 태그를 각인한다.
    init(
        createdAt: Date = .now, preset: FilmPreset, frame: FrameStyle,
        weather: WeatherSnapshot?, moodTag: MoodTag
    ) {
        self.init(
            createdAt: createdAt, preset: preset, frame: frame,
            neighborhood: weather?.neighborhood, temperatureC: weather?.temperatureC,
            condition: weather?.condition, moodTag: weather == nil ? moodTag : nil
        )
    }
}
