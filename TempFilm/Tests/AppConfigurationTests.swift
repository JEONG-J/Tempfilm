//
//  AppConfigurationTests.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import Foundation
import Testing

@Suite("앱 번들 — Info.plist 설정")
struct AppConfigurationTests {
    @Test(
        "권한 사용 문구가 비어 있지 않다",
        arguments: [
            "NSCameraUsageDescription",
            "NSLocationWhenInUseUsageDescription",
            "NSPhotoLibraryAddUsageDescription",
        ]
    )
    func usageDescriptionExists(key: String) {
        let description = Bundle.main.object(forInfoDictionaryKey: key) as? String

        #expect(description?.isEmpty == false)
    }
}
