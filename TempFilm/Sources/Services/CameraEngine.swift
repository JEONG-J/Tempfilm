//
//  CameraEngine.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreImage
import Observation
import Synchronization

enum CameraStatus: Sendable {
    case idle
    case running
    case unauthorized
    case failed
}

/// 카메라 원천. 실기기는 `LiveCameraFeed`, 시뮬레이터 디버그 빌드는 `MockCameraFeed`.
protocol CameraFeed: Sendable {
    /// 권한을 확인하고 프리뷰 프레임을 `frames` 로 흘려보낸다.
    func start(frames: FrameStore) async -> CameraStatus
    func stop() async
    func capturePhoto(flash: Bool) async throws -> CIImage
}

/// 가장 최근 프리뷰 프레임. 캡처 큐에서 쓰고 Metal 그리기에서 읽는다.
final class FrameStore: Sendable {
    private let latest = Mutex<CIImage?>(nil)

    var current: CIImage? { latest.withLock { $0 } }

    func update(_ image: CIImage) {
        latest.withLock { $0 = image }
    }
}

/// 촬영 상태와 현상. 뷰는 AVFoundation 대신 이 타입만 쓴다.
@MainActor
@Observable
final class CameraEngine {
    // MARK: - Property

    private(set) var status = CameraStatus.idle
    private(set) var isDeveloping = false
    var isFlashOn = false

    @ObservationIgnored let frames = FrameStore()
    @ObservationIgnored private let feed: any CameraFeed

    init(feed: any CameraFeed) {
        self.feed = feed
    }

    // MARK: - Function

    func start() async {
        status = await feed.start(frames: frames)
    }

    func stop() async {
        await feed.stop()
    }

    /// 셔터 → 비율 자르기 → 필름 현상. 결과는 프레임 없는 필름 이미지.
    func develop(preset: FilmPreset, ratio: AspectRatio) async throws -> CGImage {
        isDeveloping = true
        defer { isDeveloping = false }
        let photo = try await feed.capturePhoto(flash: isFlashOn)
        return try await FilmRenderer.develop(photo, preset: preset, ratio: ratio)
    }
}
