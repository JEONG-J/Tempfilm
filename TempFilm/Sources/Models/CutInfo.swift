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

    /// 각인 조각. 날씨가 있으면 날짜·동네·기온·날씨, 없으면 날짜·무드 태그.
    var stampParts: [String] {
        var parts = [createdAt.formatted(Self.stampDate)]
        if let temperatureC, let condition {
            if let neighborhood { parts.append(neighborhood) }
            parts += [Self.temperatureText(temperatureC), condition.label]
        } else if let moodTag {
            parts.append(moodTag.label)
        }
        return parts
    }

    /// "2026.12.07 · 창천동 · 12°C · 맑음"
    var stampLine: String { stampParts.joined(separator: " · ") }

    /// 폭이 모자랄 때의 두 줄: 날짜·동네 / 기온·날씨. "·" 나 한 글자만 넘어가는 줄바꿈을 막는다.
    var stampLines: [String] {
        let parts = stampParts
        guard parts.count > 2 else { return [stampLine] }
        let split = parts.count == 4 ? 2 : 1
        return [
            parts[..<split].joined(separator: " · "),
            parts[split...].joined(separator: " · "),
        ]
    }

    /// 날씨 무드. 날씨가 없으면 무드 태그를 따른다.
    var mood: WeatherMood { condition?.mood ?? moodTag?.mood ?? .clear }

    // MARK: - Function

    /// 앱 문구가 한국어뿐이라 날짜·시각도 기기 지역과 관계없이 한국어로 쓴다.
    static let korean = Locale(identifier: "ko_KR")

    /// "12월 7일"
    static func dayTitle(_ date: Date) -> String {
        date.formatted(.dateTime.month(.defaultDigits).day().locale(korean))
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
