//
//  TempFilmApp.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

@main
struct TempFilmApp: App {
    // MARK: - Property

    @State private var camera: CameraEngine
    @State private var weather: LocationWeatherService
    private let container: ModelContainer

    init() {
        #if DEBUG && targetEnvironment(simulator)
        // 시뮬레이터에는 카메라가 없고 WeatherKit 은 등록된 App ID 서명이 없으면 실패한다.
        _camera = State(initialValue: CameraEngine(feed: MockCameraFeed()))
        _weather = State(initialValue: LocationWeatherService(
            source: MockWeatherSource(
                isDenied: DebugLaunch.deniesWeather, mood: DebugLaunch.weatherMood
            )
        ))
        #else
        _camera = State(initialValue: CameraEngine(feed: LiveCameraFeed()))
        _weather = State(initialValue: LocationWeatherService(source: LiveWeatherSource()))
        #endif

        #if DEBUG
        let inMemory = DebugLaunch.seedsSampleShots
        #else
        let inMemory = false
        #endif
        do {
            container = try ModelContainer(
                for: Shot.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory)
            )
        } catch {
            fatalError("SwiftData 저장소를 열지 못했어요: \(error)")
        }
    }

    // MARK: - Body

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(camera)
                .environment(weather)
                .preferredColorScheme(.dark)
                .tint(.amber)
        }
        .modelContainer(container)
    }
}
