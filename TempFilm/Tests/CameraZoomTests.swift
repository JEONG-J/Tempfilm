//
//  CameraZoomTests.swift
//  TempFilm
//
//  Created by euijjang97 on 12/10/26.
//

import CoreImage
import Testing
@testable import TempFilm

struct CameraZoomTests {
    @Test(arguments: [
        (CGFloat(1.0), [ZoomLevel.one]),
        (CGFloat(1.99), [ZoomLevel.one]),
        (CGFloat(2.0), [ZoomLevel.one, ZoomLevel.two]),
        (CGFloat(15), [ZoomLevel.one, ZoomLevel.two]),
    ])
    func availableLevels(maxFactor: CGFloat, expected: [ZoomLevel]) {
        #expect(ZoomLevel.available(maxFactor: maxFactor) == expected)
    }

    @Test func devicePointCenterAndCorner() {
        let size = CGSize(width: 300, height: 400)
        let center = CameraEngine.devicePoint(
            viewPoint: CGPoint(x: 150, y: 200), viewSize: size, frameSize: size
        )
        #expect(center == CGPoint(x: 0.5, y: 0.5))
        let corner = CameraEngine.devicePoint(
            viewPoint: .zero, viewSize: size, frameSize: size
        )
        #expect(corner == CGPoint(x: 0, y: 1))
    }

    @Test func devicePointCorrectsAspectFillCrop() {
        let point = CameraEngine.devicePoint(
            viewPoint: .zero, viewSize: CGSize(width: 300, height: 300),
            frameSize: CGSize(width: 3024, height: 4032)
        )
        #expect(abs(point.x - 0.125) < 1e-9)
        #expect(point.y == 1)
    }

    @Test func devicePointClampsOutsideView() {
        let size = CGSize(width: 300, height: 400)
        let point = CameraEngine.devicePoint(
            viewPoint: CGPoint(x: -50, y: 900), viewSize: size, frameSize: size
        )
        #expect(point == CGPoint(x: 1, y: 1))
    }

    #if DEBUG
    @Test func mockZoomCropsCenter() {
        let image = CIImage(color: .red).cropped(to: CGRect(x: 0, y: 0, width: 1000, height: 800))
        let zoomed = MockCameraFeed.zoomed(image, factor: 2)
        #expect(zoomed.extent == CGRect(x: 0, y: 0, width: 500, height: 400))
        #expect(MockCameraFeed.zoomed(image, factor: 1).extent == image.extent)
    }

    @MainActor
    @Test func engineZoomsThroughMockFeed() async throws {
        let feed = MockCameraFeed()
        try #require(!feed.scenes.isEmpty)
        let engine = CameraEngine(feed: feed)
        await engine.start()
        let before = try #require(engine.frames.current).extent.width
        await engine.setZoom(.two)
        #expect(engine.zoom == .two)
        #expect(engine.zoomLevels == [.one, .two])
        let after = try #require(engine.frames.current).extent.width
        #expect(abs(after - before / 2) < 1)
    }
    #endif
}
