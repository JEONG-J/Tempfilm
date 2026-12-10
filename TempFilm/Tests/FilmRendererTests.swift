//
//  FilmRendererTests.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import Testing
@testable import TempFilm

@Suite("FilmRenderer")
struct FilmRendererTests {
    @Test(
        "가운데 기준으로 비율에 맞춰 자른다",
        arguments: [
            (
                CGSize(width: 3000, height: 4000), AspectRatio.fourFive,
                CGRect(x: 0, y: 125, width: 3000, height: 3750)
            ),
            (
                CGSize(width: 4000, height: 3000), .threeFour,
                CGRect(x: 875, y: 0, width: 2250, height: 3000)
            ),
            (
                CGSize(width: 3000, height: 4000), .threeFour,
                CGRect(x: 0, y: 0, width: 3000, height: 4000)
            ),
        ]
    )
    func crop(size: CGSize, ratio: AspectRatio, expected: CGRect) {
        let extent = CGRect(origin: .zero, size: size)
        let rect = FilmRenderer.cropRect(for: extent, ratio: ratio.value)

        #expect(rect == expected)
    }

    @Test(
        "스토리·피드는 정해진 크기로, 원본은 프레임 크기로 내보낸다",
        arguments: [
            (FilmRenderer.ExportLayout.story, CGSize(width: 1080, height: 1920)),
            (.feed, CGSize(width: 1080, height: 1350)),
        ]
    )
    func exportSize(layout: FilmRenderer.ExportLayout, expected: CGSize) async throws {
        let url = try Self.writeSamplePhoto()
        defer { try? FileManager.default.removeItem(at: url) }

        let data = try await FilmRenderer.export(
            fileURL: url, info: Self.info(.polaroid), layout: layout
        )

        #expect(Self.pixelSize(data) == expected)
    }

    @Test("폴라로이드는 사진보다 크고, 프레임 없음은 사진 크기 그대로다")
    func framedSize() async throws {
        let url = try Self.writeSamplePhoto()
        defer { try? FileManager.default.removeItem(at: url) }

        let polaroid = try await FilmRenderer.export(
            fileURL: url, info: Self.info(.polaroid), layout: .original
        )
        let none = try await FilmRenderer.export(
            fileURL: url, info: Self.info(.none), layout: .original
        )

        let polaroidSize = try #require(Self.pixelSize(polaroid))
        #expect(polaroidSize.width > 600 && polaroidSize.height > 800)
        #expect(Self.pixelSize(none) == CGSize(width: 600, height: 800))
    }

    @Test("동네를 끄고 켜도 폴라로이드 크기가 같다")
    func neighborhoodToggleKeepsFrameSize() throws {
        let photo = Self.greyPhoto(width: 600, height: 800)
        let info = Self.info(.polaroid)

        let shown = FilmRenderer.framed(photo, info: info, style: .polaroid)
        let hidden = FilmRenderer.framed(
            photo, info: info.showingNeighborhood(false), style: .polaroid
        )

        #expect(shown.width == hidden.width && shown.height == hidden.height)
    }

    @Test("Mono Tri-X 는 어두운 회색을 검정으로 뭉개지 않는다")
    func monoKeepsShadowDetail() async throws {
        let grey = CIImage(color: CIColor(red: 0.25, green: 0.25, blue: 0.25))
            .cropped(to: CGRect(x: 0, y: 0, width: 300, height: 400))

        let output = try await FilmRenderer.develop(grey, preset: .monoTriX, ratio: .threeFour)

        // 선형 작업 공간에서는 0.25 회색이 대비 1.35 를 거쳐 0 이 된다. sRGB 기준이면 약 0.2.
        let center = try #require(
            output.cropping(to: CGRect(x: 100, y: 150, width: 100, height: 100))
        )
        #expect(Self.averageLevel(center) > 0.08)
    }

    @Test("모든 필름은 입력과 같은 범위의 이미지를 낸다", arguments: FilmPreset.allCases)
    func applyKeepsExtent(preset: FilmPreset) {
        let input = CIImage(color: CIColor(red: 0.4, green: 0.5, blue: 0.6))
            .cropped(to: CGRect(x: 0, y: 0, width: 120, height: 160))

        let output = FilmRenderer.apply(preset, to: input)

        #expect(output.extent == input.extent)
    }

    @Test("사진 자리는 프레임 이미지에서 사진이 그려진 곳과 맞는다", arguments: [
        FrameStyle.polaroid, .film35, .none,
    ])
    func photoRectMatchesDrawnPhoto(style: FrameStyle) throws {
        let photo = Self.greyPhoto(width: 600, height: 800)
        let framed = FilmRenderer.framed(photo, info: Self.info(style), style: style)
        let rect = FilmRenderer.photoRect(photoSize: CGSize(width: 600, height: 800), style: style)

        let photoLevel = Self.averageLevel(photo)
        let inside = try #require(framed.cropping(to: rect.insetBy(dx: 4, dy: 4)))
        #expect(abs(Self.averageLevel(inside) - photoLevel) < 0.05)
        let topEdge = CGRect(x: rect.minX + 4, y: rect.minY + 1, width: rect.width - 8, height: 3)
        let edge = try #require(framed.cropping(to: topEdge))
        #expect(abs(Self.averageLevel(edge) - photoLevel) < 0.05)
        if rect.minY >= 4 {
            let margin = CGRect(x: rect.minX, y: rect.minY - 4, width: rect.width, height: 3)
            let outside = try #require(framed.cropping(to: margin))
            #expect(abs(Self.averageLevel(outside) - photoLevel) > 0.3)
        }
    }

    // MARK: - Function

    private static func greyPhoto(width: Int, height: Int) -> CGImage {
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        context.setFillColor(CGColor(gray: 0.5, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    /// 8비트 RGBA 이미지의 평균 밝기(0...1)
    private static func averageLevel(_ image: CGImage) -> Double {
        let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let pixels = UnsafeBufferPointer(
            start: context.data!.assumingMemoryBound(to: UInt8.self),
            count: image.width * image.height * 4
        )
        let sum = pixels.enumerated().reduce(0) { $1.offset % 4 == 3 ? $0 : $0 + Int($1.element) }
        return Double(sum) / Double(image.width * image.height * 3) / 255
    }

    private static func info(_ frame: FrameStyle) -> CutInfo {
        CutInfo(
            createdAt: .now, preset: .warmDaylight, frame: frame,
            neighborhood: "창천동", temperatureC: 12, condition: .clear
        )
    }

    private static func writeSamplePhoto() throws -> URL {
        let context = CGContext(
            data: nil, width: 600, height: 800, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        context.setFillColor(CGColor(red: 0.8, green: 0.5, blue: 0.3, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 600, height: 800))
        let data = try #require(FilmRenderer.jpegData(context.makeImage()!))
        let url = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString + ".jpg")
        try data.write(to: url)
        return url
    }

    private static func pixelSize(_ data: Data) -> CGSize? {
        guard
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)
                as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return CGSize(width: width, height: height)
    }
}
