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

    // MARK: - Function

    func start(frames store: FrameStore) async -> CameraStatus {
        frames.withLock { $0 = store }
        guard !scenes.isEmpty else { return .failed }
        store.update(scenes[index.withLock { $0 }])
        return .running
    }

    func stop() async {}

    func capturePhoto(flash: Bool) async throws -> CIImage {
        guard !scenes.isEmpty else { throw FilmRenderer.RenderError.failed }
        let current = index.withLock { index in
            defer { index = (index + 1) % scenes.count }
            return index
        }
        frames.withLock { $0 }?.update(scenes[(current + 1) % scenes.count])
        return scenes[current]
    }
}
#endif
