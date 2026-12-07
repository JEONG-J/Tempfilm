//
//  OpenMeteo.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreLocation
import Foundation

/// WeatherKit 을 못 쓸 때의 대체 날씨(Open-Meteo, CC BY 4.0, 키 없음).
enum OpenMeteo {
    struct Response: Decodable {
        struct Current: Decodable {
            let temperature: Double
            let weatherCode: Int
            let isDay: Int

            enum CodingKeys: String, CodingKey {
                case temperature = "temperature_2m"
                case weatherCode = "weather_code"
                case isDay = "is_day"
            }
        }

        let current: Current
    }

    /// 좌표는 소수 둘째 자리(약 1km)로 줄여 보낸다.
    static func url(latitude: Double, longitude: Double) -> URL {
        URL(string: String(
            format: "https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f"
                + "&current=temperature_2m,weather_code,is_day",
            latitude, longitude
        ))!
    }

    static func decode(
        _ data: Data
    ) throws -> (temperature: Double, condition: SkyCondition, isDay: Bool) {
        let current = try JSONDecoder().decode(Response.self, from: data).current
        let condition = SkyCondition(weatherCode: current.weatherCode)
        return (current.temperature, condition, current.isDay == 1)
    }

    static func current(
        at coordinate: CLLocationCoordinate2D
    ) async throws -> (temperature: Double, condition: SkyCondition, isDay: Bool) {
        let url = url(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw WeatherError.unavailable
        }
        return try decode(data)
    }
}
