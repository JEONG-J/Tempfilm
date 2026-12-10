//
//  MockCameraFeed.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

#if DEBUG
import CoreImage
import Foundation
import Synchronization

/// 시뮬레이터용 가짜 카메라. 번들의 장면 사진(MockScene-*.jpg)을 프리뷰로 보여 주고,
/// 셔터를 누를 때마다 다음 장면으로 넘어간다.
final class MockCameraFeed: CameraFeed {
    static let sceneNames = ["street", "riverside", "rain", "night", "park"]

    // MARK: - Property

    let scenes: [CIImage] = sceneNames.compactMap { name in
        Bundle.main.url(forResource: "MockScene-\(name)", withExtension: "jpg")
            .flatMap { CIImage(contentsOf: $0) }
    }
    private let index = Mutex(0)
    private let frames = Mutex<FrameStore?>(nil)
    private let zoomFactor = Mutex<CGFloat>(1)

    // MARK: - Function

    func start(frames store: FrameStore) async -> CameraStatus {
        frames.withLock { $0 = store }
        guard !scenes.isEmpty else { return .failed }
        let scene = scenes[index.withLock { $0 }]
        store.update(Self.zoomed(scene, factor: zoomFactor.withLock { $0 }))
        return .running
    }

    func stop() async {}

    func capturePhoto(flash: Bool) async throws -> CIImage {
        guard !scenes.isEmpty else { throw FilmRenderer.RenderError.failed }
        let current = index.withLock { index in
            defer { index = (index + 1) % scenes.count }
            return index
        }
        let factor = zoomFactor.withLock { $0 }
        frames.withLock { $0 }?.update(
            Self.zoomed(scenes[(current + 1) % scenes.count], factor: factor)
        )
        return Self.zoomed(scenes[current], factor: factor)
    }

    func maxZoomFactor() async -> CGFloat { 2 }

    func setZoom(_ factor: CGFloat) async -> CGFloat {
        let applied = min(max(factor, 1), 2)
        zoomFactor.withLock { $0 = applied }
        if !scenes.isEmpty {
            frames.withLock { $0 }?.update(
                Self.zoomed(scenes[index.withLock { $0 }], factor: applied)
            )
        }
        return applied
    }

    func focus(at devicePoint: CGPoint) async {}

    /// 가운데를 1/factor 만큼 잘라 원점을 0 으로 옮긴다. 실기기 videoZoomFactor 의 중앙 크롭을 흉내 낸다.
    static func zoomed(_ image: CIImage, factor: CGFloat) -> CIImage {
        guard factor > 1 else { return image }
        let extent = image.extent
        let crop = CGRect(
            x: extent.midX - extent.width / factor / 2,
            y: extent.midY - extent.height / factor / 2,
            width: extent.width / factor, height: extent.height / factor
        )
        return image.cropped(to: crop)
            .transformed(by: CGAffineTransform(translationX: -crop.minX, y: -crop.minY))
    }
}
#endif
