//
//  DebugLaunch.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

#if DEBUG
import SwiftData

/// 디버그 실행 인자. 시뮬레이터 캡처용.
/// `-tab camera|darkroom|lab` `-seedSampleShots` `-denyWeather` `-showResult` `-showDetail`
/// `-showSwapSheet` `-showSettings` `-scrollToBottom`
/// `-weatherMood clear|rain|cloudy|snow|night` `-zoom 2` `-showFocus`
enum DebugLaunch {
    struct Result {
        var tab: AppTab?
        var detail: Shot?
        var result: Shot?
        var showsSwapSheet = false
        var showsSettings = false
    }

    private static let arguments = ProcessInfo.processInfo.arguments

    static var deniesWeather: Bool { arguments.contains("-denyWeather") }
    static var seedsSampleShots: Bool { arguments.contains("-seedSampleShots") }

    static var showsFocus: Bool { arguments.contains("-showFocus") }

    /// `-zoom` 값(1 또는 2). 없거나 모르는 값이면 nil.
    static var zoom: ZoomLevel? {
        guard let index = arguments.firstIndex(of: "-zoom"), index + 1 < arguments.count
        else { return nil }
        return Double(arguments[index + 1]).flatMap { ZoomLevel(rawValue: CGFloat($0)) }
    }

    /// `-weatherMood` 값. 없거나 모르는 값이면 clear.
    static var weatherMood: WeatherMood {
        guard let index = arguments.firstIndex(of: "-weatherMood"), index + 1 < arguments.count
        else { return .clear }
        return switch arguments[index + 1] {
        case "rain": .rain
        case "cloudy": .cloudy
        case "snow": .snow
        case "night": .night
        default: .clear
        }
    }

    // MARK: - Function

    @MainActor
    static func apply(to context: ModelContext) async -> Result {
        var result = Result()
        if let index = arguments.firstIndex(of: "-tab"), index + 1 < arguments.count {
            result.tab = AppTab(rawValue: arguments[index + 1])
        }
        var latest: Shot?
        if seedsSampleShots {
            latest = await seed(into: context)
        }
        if arguments.contains("-showDetail") {
            result.tab = .darkroom
            result.detail = latest
        }
        if arguments.contains("-showResult") { result.result = latest }
        result.showsSwapSheet = arguments.contains("-showSwapSheet")
        result.showsSettings = arguments.contains("-showSettings")
        return result
    }

    /// 오늘 폴라로이드 2컷 + 어제 35mm 3컷. 가장 최근 컷을 돌려준다.
    @MainActor
    private static func seed(into context: ModelContext) async -> Shot? {
        let scenes = MockCameraFeed().scenes
        guard scenes.count == MockCameraFeed.sceneNames.count else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        func at(_ day: Date, _ hour: Int, _ minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
        }
        let samples: [(scene: Int, info: CutInfo)] = [
            (1, CutInfo(createdAt: at(yesterday, 17, 10), preset: .monoTriX, frame: .film35,
                        moodTag: .sunset)),
            (2, CutInfo(createdAt: at(yesterday, 18, 25), preset: .rainyCool, frame: .film35,
                        neighborhood: "연남동", temperatureC: 9, condition: .rain)),
            (3, CutInfo(createdAt: at(yesterday, 21, 40), preset: .nightCine, frame: .film35,
                        neighborhood: "연남동", temperatureC: 7.6, condition: .cloudy)),
            (4, CutInfo(createdAt: at(today, 9, 5), preset: .warmDaylight, frame: .polaroid,
                        neighborhood: "창천동", temperatureC: 10.8, condition: .clear)),
            (0, CutInfo(createdAt: at(today, 15, 20), preset: .warmDaylight, frame: .polaroid,
                        memo: "퇴근길 골목에 노을이 걸렸다",
                        neighborhood: "창천동", temperatureC: 12, condition: .clear)),
        ]
        var latest: Shot?
        for sample in samples {
            guard
                let image = try? await FilmRenderer.develop(
                    scenes[sample.scene], preset: sample.info.preset, ratio: .threeFour
                ),
                let fileName = try? await Shot.writeFile(image)
            else { continue }
            let shot = Shot(info: sample.info, fileName: fileName)
            context.insert(shot)
            latest = shot
        }
        return latest
    }
}
#endif

extension View {
    /// 디버그 캡처용: `-scrollToBottom` 이면 스크롤을 맨 아래에서 시작한다. 릴리스에서는 아무것도 안 한다.
    func debugScrollAnchor() -> some View {
        #if DEBUG
        defaultScrollAnchor(
            ProcessInfo.processInfo.arguments.contains("-scrollToBottom") ? .bottom : nil,
            for: .initialOffset
        )
        #else
        self
        #endif
    }
}
