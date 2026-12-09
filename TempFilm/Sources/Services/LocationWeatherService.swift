//
//  LocationWeatherService.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreLocation
import MapKit
import Observation
import WeatherKit

enum WeatherError: Error {
    case denied
    case unavailable
}

/// 현재 위치의 동네·날씨 원천. 실기기는 `LiveWeatherSource`, 시뮬레이터 디버그 빌드는 `MockWeatherSource`.
protocol WeatherSource: Sendable {
    func current() async throws -> WeatherSnapshot
}

/// 위치·날씨 상태. 뷰는 CoreLocation·WeatherKit 대신 이 타입만 쓴다.
@MainActor
@Observable
final class LocationWeatherService {
    enum State: Equatable {
        case loading
        case ready(WeatherSnapshot)
        /// 위치 권한 거부
        case denied
        /// 위치나 날씨를 못 읽음(네트워크 등)
        case failed
    }

    // MARK: - Property

    private(set) var state = State.loading
    @ObservationIgnored private let source: any WeatherSource

    var snapshot: WeatherSnapshot? {
        if case .ready(let snapshot) = state { snapshot } else { nil }
    }

    init(source: any WeatherSource) {
        self.source = source
    }

    // MARK: - Function

    /// 10분 안에 읽은 값이 있으면 다시 읽지 않는다. `force` 는 설정의 "지금 새로고침".
    func refresh(force: Bool = false) async {
        if !force, let snapshot, snapshot.updatedAt.timeIntervalSinceNow > -600 { return }
        if snapshot == nil { state = .loading }
        do {
            state = .ready(try await source.current())
        } catch WeatherError.denied {
            state = .denied
        } catch {
            state = .failed
        }
    }

    /// WeatherKit 표기(마크·법적 고지). 못 읽으면 고정 법적 고지 주소만 돌려준다.
    func attribution() async -> (mark: URL?, legal: URL) {
        guard let attribution = try? await WeatherService.shared.attribution else {
            return (nil, URL(string: "https://weatherkit.apple.com/legal-attribution.html")!)
        }
        return (attribution.combinedMarkDarkURL, attribution.legalPageURL)
    }
}

/// CoreLocation → 역지오코딩(동네) + WeatherKit, 실패하면 Open-Meteo.
struct LiveWeatherSource: WeatherSource {
    func current() async throws -> WeatherSnapshot {
        let location = try await currentLocation()
        async let neighborhood = neighborhood(of: location)
        var reading: (temperature: Double, condition: SkyCondition, isDay: Bool)
        var source = WeatherSnapshot.Source.weatherKit
        do {
            let weather = try await WeatherService.shared.weather(
                for: location, including: .current
            )
            reading = (
                weather.temperature.converted(to: .celsius).value,
                SkyCondition(weather.condition),
                weather.isDaylight
            )
        } catch {
            reading = try await OpenMeteo.current(at: location.coordinate)
            source = .openMeteo
        }
        return WeatherSnapshot(
            neighborhood: await neighborhood,
            temperatureC: reading.temperature,
            condition: reading.condition,
            isDay: reading.isDay,
            updatedAt: .now,
            source: source
        )
    }

    /// 첫 위치 하나. 권한 거부면 `.denied`, 15초 안에 못 받으면 `.unavailable`.
    private func currentLocation() async throws -> CLLocation {
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }
        return try await withThrowingTaskGroup(of: CLLocation.self) { group in
            group.addTask {
                for try await update in CLLocationUpdate.liveUpdates() {
                    if update.authorizationDenied || update.authorizationDeniedGlobally
                        || update.authorizationRestricted {
                        throw WeatherError.denied
                    }
                    if let location = update.location { return location }
                }
                throw WeatherError.unavailable
            }
            group.addTask {
                try await Task.sleep(for: .seconds(15))
                throw WeatherError.unavailable
            }
            defer { group.cancelAll() }
            return try await group.next()!
        }
    }

    /// 동(sub-locality). 없으면 구 이름, 그것도 없으면 시 이름.
    private func neighborhood(of location: CLLocation) async -> String? {
        // shortcut: SDK 에 동 단위 필드가 없다. 도로명 주소만 오는 지점은 약 60m 옮겨 다시 묻고
        // shortAddress 에서 동을 뽑는다. 행정 경계 근처는 이웃 동이 나올 수 있다.
        // 끝내 동이 없으면 처음 받은 응답의 구, 그것도 없으면 cityName 순으로 떨어진다.
        // MapKit 이 동 필드를 주면 바꾼다.
        let step = 0.0006
        let offsets = [(0.0, 0.0), (step, 0), (-step, 0), (0, step), (0, -step)]
        var gu: String?
        var city: String?
        for (dLat, dLon) in offsets {
            let point = CLLocation(
                latitude: location.coordinate.latitude + dLat,
                longitude: location.coordinate.longitude + dLon
            )
            guard
                let request = MKReverseGeocodingRequest(location: point),
                let item = try? await request.mapItems.first
            else { continue }
            let address = [item.address?.shortAddress ?? ""]
            if let dong = Self.dongName(in: address) { return dong }
            if gu == nil { gu = Self.guName(in: address) }
            if city == nil { city = item.addressRepresentations?.cityName }
        }
        return gu ?? city
    }

    /// 주소 문자열들에서 처음 나오는 구 이름. 없으면 nil. 영문("Seocho-gu")은 해당 없다.
    static func guName(in addresses: [String]) -> String? {
        for address in addresses {
            let token = address.split(whereSeparator: { $0 == " " || $0 == "," })
                .first { $0.count > 1 && $0.last == "구" }
            if let token { return String(token) }
        }
        return nil
    }

    /// 주소 문자열들에서 처음 나오는 동·읍·면 이름. 없으면 nil. ("성수동2가" 처럼 가 붙은 동 포함)
    static func dongName(in addresses: [String]) -> String? {
        for address in addresses {
            for token in address.split(whereSeparator: { $0 == " " || $0 == "," }) {
                guard token.count > 1, let last = token.last else { continue }
                let isDong = "동읍면".contains(last)
                let isNumberedGa = last == "가" && token.contains("동")
                    && token.dropLast().last?.isNumber == true
                if isDong || isNumberedGa { return String(token) }
            }
        }
        return nil
    }
}

extension SkyCondition {
    init(_ condition: WeatherCondition) {
        switch condition {
        case .clear, .mostlyClear, .hot:
            self = .clear
        case .foggy, .haze, .smoky, .blowingDust:
            self = .fog
        case .drizzle, .rain, .heavyRain, .sunShowers, .freezingDrizzle, .freezingRain,
             .sleet, .hail, .tropicalStorm, .hurricane:
            self = .rain
        case .snow, .heavySnow, .flurries, .sunFlurries, .blizzard, .blowingSnow, .wintryMix:
            self = .snow
        case .thunderstorms, .isolatedThunderstorms, .scatteredThunderstorms, .strongStorms:
            self = .thunder
        default:
            self = .cloudy
        }
    }
}
