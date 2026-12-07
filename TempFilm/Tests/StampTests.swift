//
//  StampTests.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import Foundation
import Testing
@testable import TempFilm

@Suite("각인 문자열")
struct StampTests {
    private let date = Calendar.current.date(
        from: DateComponents(year: 2026, month: 12, day: 7, hour: 15, minute: 20)
    )!

    @Test("날씨가 있으면 날짜 · 동네 · 기온 · 날씨")
    func weatherStamp() {
        let info = CutInfo(
            createdAt: date, preset: .warmDaylight, frame: .polaroid,
            neighborhood: "창천동", temperatureC: 11.6, condition: .clear
        )

        #expect(info.stampLine == "2026.12.07 · 창천동 · 12°C · 맑음")
        #expect(info.stampLines == ["2026.12.07 · 창천동", "12°C · 맑음"])
    }

    @Test("위치를 못 쓰면 날짜 · 무드 태그")
    func fallbackStamp() {
        let info = CutInfo(
            createdAt: date, preset: .nightCine, frame: .film35,
            weather: nil, moodTag: .nightWalk
        )

        #expect(info.stampLine == "2026.12.07 · 밤 산책")
        #expect(info.moodTag == .nightWalk)
        #expect(info.condition == nil)
    }

    @Test("날씨가 있으면 무드 태그는 남기지 않는다")
    func weatherWinsOverMood() {
        let weather = WeatherSnapshot(
            neighborhood: nil, temperatureC: -0.4, condition: .snow, isDay: true,
            updatedAt: date, source: .mock
        )
        let info = CutInfo(
            createdAt: date, preset: .monoTriX, frame: .none, weather: weather, moodTag: .sunny
        )

        #expect(info.stampLine == "2026.12.07 · 0°C · 눈")
        #expect(info.moodTag == nil)
    }
}
