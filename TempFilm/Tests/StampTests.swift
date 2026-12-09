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

    @Test("날씨가 있으면 기온이 크게, 동네 / 날씨 · 날짜가 세부 두 줄")
    func weatherStamp() {
        let info = CutInfo(
            createdAt: date, preset: .warmDaylight, frame: .polaroid,
            neighborhood: "창천동", temperatureC: 11.6, condition: .clear
        )

        #expect(info.stampHero == "12°C")
        #expect(info.stampDetailLines == ["창천동", "맑음 · 2026.12.07"])
        #expect(info.stampLine == "12°C · 창천동 · 맑음 · 2026.12.07")
    }

    @Test("위치를 못 쓰면 무드 태그가 크게, 세부는 날짜 한 줄")
    func fallbackStamp() {
        let info = CutInfo(
            createdAt: date, preset: .nightCine, frame: .film35,
            weather: nil, moodTag: .nightWalk
        )

        #expect(info.stampHero == "밤 산책")
        #expect(info.stampDetailLines == ["2026.12.07"])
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

        #expect(info.stampHero == "0°C")
        #expect(info.stampDetailLines == ["눈", "2026.12.07"])
        #expect(info.moodTag == nil)
    }

    @Test("필름 바 추천은 장착한 필름과 다를 때만 있다")
    func recommendation() {
        #expect(WeatherMood.rain.recommendation(excluding: .warmDaylight) == .rainyCool)
        #expect(WeatherMood.clear.recommendation(excluding: .warmDaylight) == nil)
        #expect(WeatherMood.night.recommendation(excluding: .monoTriX) == .nightCine)
    }
}
