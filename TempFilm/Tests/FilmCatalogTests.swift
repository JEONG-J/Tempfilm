//
//  FilmCatalogTests.swift
//  TempFilm
//
//  Created by euijjang97 on 12/9/26.
//

import Testing
@testable import TempFilm

@Suite("FilmCatalog")
struct FilmCatalogTests {
    @Test("기존 rawValue 4개가 그대로 해석된다", arguments: [
        ("warmDaylight", FilmPreset.warmDaylight), ("rainyCool", .rainyCool),
        ("nightCine", .nightCine), ("monoTriX", .monoTriX),
    ])
    func legacyRawValues(raw: String, expected: FilmPreset) {
        #expect(FilmPreset(rawValue: raw) == expected)
    }

    @Test("전체 rawValue 12개가 정해진 목록과 같다")
    func allRawValues() {
        #expect(FilmPreset.allCases.map(\.rawValue) == [
            "warmDaylight", "goldenHour", "summerFade", "monoTriX",
            "rainyCool", "cloudyMatte", "snowBlue", "monoSoft",
            "nightCine", "neonTeal", "sodiumLamp", "monoNight",
        ])
    }

    @Test("계열마다 필름이 4종이고 이름·설명·스와치가 갖춰져 있다", arguments: FilmFamily.allCases)
    func familyContents(family: FilmFamily) {
        let presets = family.presets

        #expect(presets.count == 4)
        #expect(Set(presets.map(\.name)).count == 4)
        for preset in presets {
            #expect(!preset.summary.isEmpty)
            #expect(preset.swatch.count == 2)
        }
    }

    @Test("모든 무드의 주 추천은 그 무드의 계열에 속한다", arguments: WeatherMood.allCases)
    func suggestionBelongsToFamily(mood: WeatherMood) {
        #expect(mood.suggestedPreset.family == mood.family)
    }

    @Test("장착 필름이 주 추천이면 추천은 nil 이다", arguments: WeatherMood.allCases)
    func recommendationExcludesCurrent(mood: WeatherMood) {
        #expect(mood.recommendation(excluding: mood.suggestedPreset) == nil)
        let other = FilmPreset.allCases.first { $0 != mood.suggestedPreset }!
        #expect(mood.recommendation(excluding: other) == mood.suggestedPreset)
    }
}
