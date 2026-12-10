//
//  CameraEngine.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreGraphics
import CoreImage
import Observation
import Synchronization

enum CameraStatus: Sendable {
    case idle
    case running
    case unauthorized
    case failed
}

/// 뷰파인더 줌. 광각 렌즈 하나의 센서 중앙 크롭이다(렌즈 전환 없음).
enum ZoomLevel: CGFloat, CaseIterable, Sendable {
    case one = 1
    case two = 2

    var label: String { self == .one ? "1×" : "2×" }
    var accessibilityLabel: String { self == .one ? "줌 1배" : "줌 2배" }

    /// 장치가 낼 수 있는 최대 배율로 고를 수 있는 단계. 2 미만이면 1×만 남는다.
    static func available(maxFactor: CGFloat) -> [ZoomLevel] {
        allCases.filter { $0.rawValue <= maxFactor }
    }
}

/// 카메라 원천. 실기기는 `LiveCameraFeed`, 시뮬레이터 디버그 빌드는 `MockCameraFeed`.
protocol CameraFeed: Sendable {
    /// 권한을 확인하고 프리뷰 프레임을 `frames` 로 흘려보낸다.
    func start(frames: FrameStore) async -> CameraStatus
    func stop() async
    func capturePhoto(flash: Bool) async throws -> CIImage
    /// 지금 낼 수 있는 최대 줌 배율. 시작 전이면 1.
    func maxZoomFactor() async -> CGFloat
    /// 줌을 적용하고 실제로 적용된(최대값으로 잘린) 배율을 돌려준다.
    func setZoom(_ factor: CGFloat) async -> CGFloat
    /// 장치 좌표(가로 센서 기준 0...1)의 한 점에 초점·노출을 한 번 맞춘다.
    func focus(at devicePoint: CGPoint) async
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
    private(set) var zoom = ZoomLevel.one
    private(set) var zoomLevels: [ZoomLevel] = [.one]

    @ObservationIgnored let frames = FrameStore()
    @ObservationIgnored private let feed: any CameraFeed

    init(feed: any CameraFeed) {
        self.feed = feed
    }

    // MARK: - Function

    func start() async {
        status = await feed.start(frames: frames)
        guard status == .running else { return }
        zoomLevels = ZoomLevel.available(maxFactor: await feed.maxZoomFactor())
        // 탭을 오가며 stop/start 를 거쳐도 화면 캡슐과 장치 배율을 맞춘다.
        if zoomLevels.contains(zoom) {
            _ = await feed.setZoom(zoom.rawValue)
        } else {
            zoom = .one
        }
    }

    func setZoom(_ level: ZoomLevel) async {
        guard status == .running else { return }
        let applied = await feed.setZoom(level.rawValue)
        zoom = ZoomLevel(rawValue: applied) ?? .one
        if applied < level.rawValue {
            zoomLevels = ZoomLevel.available(maxFactor: applied)
        }
    }

    /// 뷰파인더 안의 탭 위치에 초점·노출을 맞춘다.
    func focus(at viewPoint: CGPoint, in viewSize: CGSize) async {
        guard status == .running, let frame = frames.current else { return }
        let point = Self.devicePoint(
            viewPoint: viewPoint, viewSize: viewSize, frameSize: frame.extent.size
        )
        await feed.focus(at: point)
    }

    /// 뷰파인더 좌표 → 장치 좌표. 프리뷰의 aspect-fill 중앙 크롭을 되돌린 뒤
    /// 세로 화면을 가로 센서 좌표로 돌린다. 회전 방향은 실기기 미검증(명세 E2).
    nonisolated static func devicePoint(
        viewPoint: CGPoint, viewSize: CGSize, frameSize: CGSize
    ) -> CGPoint {
        guard viewSize.width > 0, viewSize.height > 0,
              frameSize.width > 0, frameSize.height > 0
        else { return CGPoint(x: 0.5, y: 0.5) }
        let scale = max(viewSize.width / frameSize.width, viewSize.height / frameSize.height)
        let shownWidth = frameSize.width * scale
        let shownHeight = frameSize.height * scale
        let fx = (viewPoint.x - (viewSize.width - shownWidth) / 2) / shownWidth
        let fy = (viewPoint.y - (viewSize.height - shownHeight) / 2) / shownHeight
        return CGPoint(x: min(max(fy, 0), 1), y: 1 - min(max(fx, 0), 1))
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
