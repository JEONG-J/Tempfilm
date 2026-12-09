//
//  FilmRenderer.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// 필름 색감·그레인·비네트(CoreImage)와 프레임·각인(UIKit 그리기).
/// 라이브 프리뷰와 저장본이 같은 `apply(_:to:)` 를 쓴다.
enum FilmRenderer {
    enum RenderError: Error {
        case failed
    }

    /// 내보내기 캔버스
    enum ExportLayout: Sendable {
        case original
        case story
        case feed

        /// 고정 캔버스 크기(px). 원본은 프레임 이미지 크기를 그대로 쓴다.
        var canvas: CGSize? {
            switch self {
            case .original: nil
            case .story: CGSize(width: 1080, height: 1920)
            case .feed: CGSize(width: 1080, height: 1350)
            }
        }
    }

    // MARK: - Property

    /// 프리셋 값은 sRGB 감마 값 기준으로 정했다. 기본 선형 작업 공간이면 대비 기준점이 밀려 어둠이 뭉개진다.
    static let context = CIContext(options: [
        .workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, .cacheIntermediates: false,
    ])

    /// 저장본 긴 변(px)
    static let developedLongEdge: CGFloat = 2400

    // MARK: - Filter

    static func apply(_ preset: FilmPreset, to source: CIImage) -> CIImage {
        var image = source
        switch preset {
        case .warmDaylight:
            image = matrix(image, r: 1.08, g: 1.0, b: 0.86, bias: (0.02, 0.005, -0.01))
            image = colorControls(image, saturation: 1.12, contrast: 1.02)
            image = image.applyingFilter(
                "CIHighlightShadowAdjust", parameters: ["inputHighlightAmount": 0.75]
            )
            image = vignette(grain(image, amount: 0.10, scale: 1.0), intensity: 0.6)
        case .rainyCool:
            image = matrix(image, r: 0.88, g: 0.97, b: 1.06, bias: (0.05, 0.06, 0.08))
            image = colorControls(image, saturation: 0.68, contrast: 0.88)
            image = vignette(grain(image, amount: 0.12, scale: 1.0), intensity: 0.7)
        case .nightCine:
            image = matrix(image, r: 1.02, g: 0.95, b: 0.98, bias: (-0.01, 0.035, 0.05))
            // 하이라이트 주변 붉은 번짐(halation)
            let halo = source.clampedToExtent()
                .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 22])
                .cropped(to: source.extent)
            image = matrix(halo, r: 0.55, g: 0.08, b: 0.06)
                .applyingFilter(
                    "CIScreenBlendMode", parameters: [kCIInputBackgroundImageKey: image]
                )
            image = image.applyingFilter(
                "CIBloom", parameters: [kCIInputRadiusKey: 14, kCIInputIntensityKey: 0.7]
            )
            image = colorControls(image, saturation: 1.05, contrast: 1.08)
            image = vignette(grain(image, amount: 0.26, scale: 1.6), intensity: 0.9)
        case .monoTriX:
            image = colorControls(image, saturation: 0, contrast: 1.35, brightness: -0.02)
            image = vignette(grain(image, amount: 0.30, scale: 1.8), intensity: 0.9)
        case .goldenHour:
            image = matrix(image, r: 1.16, g: 0.98, b: 0.72, bias: (0.04, 0.01, 0))
            image = colorControls(image, saturation: 1.22, contrast: 1.06)
            image = highlights(image, 0.8)
            image = vignette(grain(image, amount: 0.12, scale: 1.0), intensity: 0.9)
        case .summerFade:
            image = matrix(image, r: 0.98, g: 1.02, b: 0.94, bias: (0.07, 0.075, 0.06))
            image = colorControls(image, saturation: 0.82, contrast: 0.84, brightness: 0.02)
            image = vignette(grain(image, amount: 0.10, scale: 1.0), intensity: 0.3)
        case .cloudyMatte:
            image = matrix(image, r: 1.0, g: 0.99, b: 0.96, bias: (0.05, 0.048, 0.045))
            image = colorControls(image, saturation: 0.78, contrast: 0.9)
            image = vignette(grain(image, amount: 0.14, scale: 1.1), intensity: 0.5)
        case .snowBlue:
            image = matrix(image, r: 0.92, g: 1.0, b: 1.1, bias: (0.02, 0.04, 0.08))
            image = colorControls(image, saturation: 0.86, contrast: 0.96, brightness: 0.05)
            image = highlights(image, 0.85)
            image = vignette(grain(image, amount: 0.08, scale: 1.0), intensity: 0.3)
        case .monoSoft:
            image = colorControls(image, saturation: 0, contrast: 0.92, brightness: 0.02)
            image = matrix(image, r: 1, g: 1, b: 1, bias: (0.04, 0.04, 0.045))
            image = vignette(grain(image, amount: 0.16, scale: 1.0), intensity: 0.5)
        case .neonTeal:
            image = matrix(image, r: 1.08, g: 0.92, b: 1.06, bias: (-0.02, 0.045, 0.07))
            image = bloom(image, radius: 10, intensity: 0.5)
            image = colorControls(image, saturation: 1.25, contrast: 1.12)
            image = vignette(grain(image, amount: 0.22, scale: 1.5), intensity: 0.9)
        case .sodiumLamp:
            image = matrix(image, r: 1.12, g: 1.0, b: 0.70, bias: (0.02, 0.015, -0.02))
            image = colorControls(image, saturation: 0.9, contrast: 1.15, brightness: -0.03)
            image = vignette(grain(image, amount: 0.22, scale: 1.4), intensity: 1.1)
        case .monoNight:
            image = colorControls(image, saturation: 0, contrast: 1.5, brightness: -0.05)
            image = vignette(grain(image, amount: 0.38, scale: 2.2), intensity: 1.2)
        }
        return image.cropped(to: source.extent)
    }

    /// 가운데 기준으로 `ratio`(가로÷세로)에 맞춰 자른 영역
    static func cropRect(for extent: CGRect, ratio: CGFloat) -> CGRect {
        var rect = extent
        if extent.width / extent.height > ratio {
            rect.size.width = (extent.height * ratio).rounded()
            rect.origin.x = extent.midX - rect.width / 2
        } else {
            rect.size.height = (extent.width / ratio).rounded()
            rect.origin.y = extent.midY - rect.height / 2
        }
        return rect.integral
    }

    /// 촬영 원본 → 비율 자르기 → 축소 → 필름 적용
    @concurrent
    static func develop(
        _ photo: CIImage, preset: FilmPreset, ratio: AspectRatio
    ) async throws -> CGImage {
        let crop = cropRect(for: photo.extent, ratio: ratio.value)
        var image = photo.cropped(to: crop)
        image = image.transformed(by: .init(translationX: -crop.minX, y: -crop.minY))
        let scale = min(1, developedLongEdge / max(crop.width, crop.height))
        if scale < 1 {
            image = image.applyingFilter(
                "CILanczosScaleTransform", parameters: [kCIInputScaleKey: scale]
            )
        }
        let extent = CGRect(origin: .zero, size: image.extent.size).integral
        image = apply(preset, to: image.cropped(to: extent))
        guard let output = context.createCGImage(
            image, from: extent, format: .RGBA8,
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)
        ) else { throw RenderError.failed }
        return output
    }

    // MARK: - File

    static func jpegData(_ image: CGImage, quality: CGFloat = 0.9) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data, UTType.jpeg.identifier as CFString, 1, nil
        ) else { return nil }
        let options = [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary
        CGImageDestinationAddImage(destination, image, options)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// 긴 변을 `maxPixel` 이하로 줄여 읽는다(목록 썸네일용).
    static func loadImage(at url: URL, maxPixel: CGFloat) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }

    // MARK: - Frame

    /// 프레임과 각인을 입힌 이미지. 화면 표시와 내보내기가 같은 그림을 쓴다.
    static func framed(_ photo: CGImage, info: CutInfo, style: FrameStyle) -> CGImage {
        let width = CGFloat(photo.width)
        let height = CGFloat(photo.height)
        let unit = width / 100
        let photoRect = Self.photoRect(
            photoSize: CGSize(width: width, height: height), style: style
        )

        switch style {
        case .polaroid:
            let margin = photoRect.minX
            let textWidth = width
            let ink = UIColor(Color.paperInk)
            let stamp = StampBlock(
                info, unit: unit, heroScale: 12, color: ink,
                detailColor: ink.withAlphaComponent(0.75), width: textWidth
            )
            var memoText: NSAttributedString?
            if !info.memo.isEmpty {
                memoText = NSAttributedString(string: info.memo, attributes: [
                    .font: UIFont.systemFont(ofSize: unit * 4.2, weight: .medium),
                    .foregroundColor: ink.withAlphaComponent(0.8),
                    .paragraphStyle: paragraphStyle(),
                ])
            }
            let memoHeight = memoText.map { textHeight($0, width: textWidth) + unit * 2 } ?? 0
            let band = max(unit * 24, stamp.size.height + memoHeight + unit * 10)
            let size = CGSize(width: width + margin * 2, height: height + margin + band)
            return render(size) { context in
                UIColor(Color.paper).setFill()
                context.fill(CGRect(origin: .zero, size: size))
                draw(photo, in: photoRect, context)
                var y = margin + height + (band - stamp.size.height - memoHeight) / 2
                if let memoText {
                    memoText.draw(
                        with: CGRect(x: margin, y: y, width: textWidth, height: memoHeight),
                        options: .usesLineFragmentOrigin, context: nil
                    )
                    y += memoHeight
                }
                stamp.draw(at: CGPoint(x: margin, y: y))
            }
        case .film35:
            let side = photoRect.minX
            let perforationBand = photoRect.minY
            let amber = UIColor(Color.amber)
            let stamp = StampBlock(
                info, unit: unit, heroScale: 11, color: amber,
                detailColor: amber.withAlphaComponent(0.8), width: width
            )
            let bottom = perforationBand + stamp.size.height + unit * 4
            let size = CGSize(width: width + side * 2, height: perforationBand + height + bottom)
            return render(size) { context in
                UIColor(Color.ink).setFill()
                context.fill(CGRect(origin: .zero, size: size))
                draw(photo, in: photoRect, context)
                UIColor.white.withAlphaComponent(0.14).setFill()
                let holeSize = CGSize(width: unit * 3.6, height: unit * 4.6)
                let rows = [
                    (perforationBand - holeSize.height) / 2,
                    perforationBand + height + (perforationBand - holeSize.height) / 2,
                ]
                for row in rows {
                    var x = side
                    while x + holeSize.width <= size.width - side {
                        let hole = CGRect(origin: CGPoint(x: x, y: row), size: holeSize)
                        UIBezierPath(roundedRect: hole, cornerRadius: unit * 0.8).fill()
                        x += holeSize.width * 2
                    }
                }
                stamp.draw(at: CGPoint(x: side, y: perforationBand * 2 + height + unit))
            }
        case .none:
            let inset = unit * 4
            let paper = UIColor(Color.paper)
            let stamp = StampBlock(
                info, unit: unit, heroScale: 10, color: paper,
                detailColor: paper.withAlphaComponent(0.9), width: width - inset * 2,
                isTrailing: true
            )
            let size = CGSize(width: width, height: height)
            return render(size) { context in
                draw(photo, in: CGRect(origin: .zero, size: size), context)
                context.cgContext.setShadow(offset: .zero, blur: unit,
                                            color: UIColor.black.withAlphaComponent(0.6).cgColor)
                stamp.draw(at: CGPoint(x: width - inset - stamp.size.width,
                                       y: height - inset - stamp.size.height))
            }
        }
    }

    /// 프레임 이미지 안 사진 자리(px, 위가 0). 띠 높이는 각인 글자마다 달라도
    /// 사진 자리는 사진 크기와 프레임만으로 정해진다. 화면의 인화 연출이 사진에만 걸리게 쓴다.
    static func photoRect(photoSize: CGSize, style: FrameStyle) -> CGRect {
        let unit = photoSize.width / 100
        let origin = switch style {
        case .polaroid: CGPoint(x: unit * 6, y: unit * 6)
        case .film35: CGPoint(x: unit * 4.5, y: unit * 9)
        case .none: CGPoint.zero
        }
        return CGRect(origin: origin, size: photoSize)
    }

    /// 내보내기용 JPEG. 스토리·피드는 잉크 배경 캔버스 가운데에 프레임 이미지를 맞춘다.
    @concurrent
    static func export(
        fileURL: URL, info: CutInfo, layout: ExportLayout
    ) async throws -> Data {
        guard let photo = loadImage(at: fileURL, maxPixel: developedLongEdge) else {
            throw RenderError.failed
        }
        let framedImage = framed(photo, info: info, style: info.frame)
        var output = framedImage
        if let canvas = layout.canvas {
            let imageSize = CGSize(width: framedImage.width, height: framedImage.height)
            let scale = min(canvas.width * 0.84 / imageSize.width,
                            canvas.height * 0.84 / imageSize.height)
            let fitted = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
            output = render(canvas) { context in
                UIColor(Color.ink).setFill()
                context.fill(CGRect(origin: .zero, size: canvas))
                let rect = CGRect(x: (canvas.width - fitted.width) / 2,
                                  y: (canvas.height - fitted.height) / 2,
                                  width: fitted.width, height: fitted.height)
                draw(framedImage, in: rect, context)
            }
        }
        guard let data = jpegData(output) else { throw RenderError.failed }
        return data
    }

    // MARK: - Function

    private static func matrix(
        _ image: CIImage, r: CGFloat, g: CGFloat, b: CGFloat,
        bias: (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
    ) -> CIImage {
        image.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: r, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: g, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: b, w: 0),
            "inputBiasVector": CIVector(x: bias.0, y: bias.1, z: bias.2, w: 0),
        ])
    }

    private static func colorControls(
        _ image: CIImage, saturation: CGFloat, contrast: CGFloat, brightness: CGFloat = 0
    ) -> CIImage {
        image.applyingFilter("CIColorControls", parameters: [
            kCIInputSaturationKey: saturation,
            kCIInputContrastKey: contrast,
            kCIInputBrightnessKey: brightness,
        ])
    }

    /// 회색 노이즈를 소프트 라이트로 얹는다. 크기는 이미지 짧은 변 1080px 기준으로 맞춘다.
    private static func grain(_ image: CIImage, amount: CGFloat, scale: CGFloat) -> CIImage {
        let relative = scale * max(1, min(image.extent.width, image.extent.height) / 1080)
        let noise = CIFilter.randomGenerator().outputImage!
            .transformed(by: CGAffineTransform(scaleX: relative, y: relative))
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 0, y: 1, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 1, z: 0, w: 0),
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: amount),
            ])
            .cropped(to: image.extent)
        return noise.applyingFilter(
            "CISoftLightBlendMode", parameters: [kCIInputBackgroundImageKey: image]
        )
    }

    private static func highlights(_ image: CIImage, _ amount: CGFloat) -> CIImage {
        image.applyingFilter(
            "CIHighlightShadowAdjust", parameters: ["inputHighlightAmount": amount]
        )
    }

    private static func bloom(_ image: CIImage, radius: CGFloat, intensity: CGFloat) -> CIImage {
        image.applyingFilter(
            "CIBloom", parameters: [kCIInputRadiusKey: radius, kCIInputIntensityKey: intensity]
        )
    }

    private static func vignette(_ image: CIImage, intensity: CGFloat) -> CIImage {
        image.applyingFilter("CIVignette", parameters: [
            kCIInputIntensityKey: intensity, kCIInputRadiusKey: 1.6,
        ])
    }

    /// 한글은 단어 단위로 줄을 바꾼다.
    private static func paragraphStyle() -> NSMutableParagraphStyle {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakStrategy = .hangulWordPriority
        return paragraph
    }

    /// 각인 블록: 큰 기온(또는 무드 태그) + 작은 세부 줄, 세로 가운데 정렬.
    /// `isTrailing` 이면 [세부][기온] 순서로 오른쪽 정렬한다(프레임 없음).
    private struct StampBlock {
        private let hero: NSAttributedString?
        private let detail: NSAttributedString
        private let heroSize: CGSize
        private let detailSize: CGSize
        private let gap: CGFloat
        private let isTrailing: Bool

        var size: CGSize {
            CGSize(width: heroSize.width + gap + detailSize.width,
                   height: max(heroSize.height, detailSize.height))
        }

        init(
            _ info: CutInfo, unit: CGFloat, heroScale: CGFloat, color: UIColor,
            detailColor: UIColor, width: CGFloat, isTrailing: Bool = false
        ) {
            let heroFont = info.hasTemperature
                ? UIFont.monospacedSystemFont(ofSize: unit * heroScale, weight: .semibold)
                : UIFont.systemFont(ofSize: unit * heroScale * 0.5, weight: .semibold)
            let hero = info.stampHero.map {
                NSAttributedString(
                    string: $0, attributes: [.font: heroFont, .foregroundColor: color]
                )
            }
            let heroSize = hero.map {
                CGSize(width: $0.size().width.rounded(.up), height: $0.size().height.rounded(.up))
            } ?? .zero
            let gap = hero == nil ? 0 : unit * 2.4
            let available = width - heroSize.width - gap

            // 가장 긴 단어가 넘치면 세부 글자만 3u 까지 줄인다. 기온은 줄이지 않는다.
            let lines = info.stampDetailLines.joined(separator: "\n")
            let words = lines.split(whereSeparator: \.isWhitespace).map(String.init)
            var font = UIFont.monospacedSystemFont(ofSize: unit * 4, weight: .medium)
            while font.pointSize > unit * 3,
                  words.contains(where: {
                      $0.size(withAttributes: [.font: font]).width > available
                  }) {
                font = font.withSize(max(unit * 3, font.pointSize * 0.92))
            }
            let paragraph = FilmRenderer.paragraphStyle()
            paragraph.lineSpacing = unit * 0.8
            paragraph.alignment = isTrailing ? .right : .left
            let detail = NSAttributedString(string: lines, attributes: [
                .font: font, .foregroundColor: detailColor, .paragraphStyle: paragraph,
            ])
            let bounds = detail.boundingRect(
                with: CGSize(width: available, height: .greatestFiniteMagnitude),
                options: .usesLineFragmentOrigin, context: nil
            )

            self.hero = hero
            self.detail = detail
            self.heroSize = heroSize
            self.detailSize = CGSize(width: min(available, bounds.width.rounded(.up) + 1),
                                     height: bounds.height.rounded(.up))
            self.gap = gap
            self.isTrailing = isTrailing
        }

        func draw(at origin: CGPoint) {
            let heroX = isTrailing ? origin.x + detailSize.width + gap : origin.x
            let detailX = isTrailing ? origin.x : origin.x + heroSize.width + gap
            hero?.draw(at: CGPoint(x: heroX, y: origin.y + (size.height - heroSize.height) / 2))
            detail.draw(
                with: CGRect(origin: CGPoint(x: detailX,
                                             y: origin.y + (size.height - detailSize.height) / 2),
                             size: detailSize),
                options: .usesLineFragmentOrigin, context: nil
            )
        }
    }

    private static func textHeight(_ text: NSAttributedString, width: CGFloat) -> CGFloat {
        text.boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin, context: nil
        ).height.rounded(.up)
    }

    private static func render(
        _ size: CGSize, _ actions: (UIGraphicsImageRendererContext) -> Void
    ) -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image(actions: actions)
        return image.cgImage!
    }

    /// UIKit 좌표(위가 0)에 CGImage 를 똑바로 그린다.
    private static func draw(
        _ image: CGImage, in rect: CGRect, _ context: UIGraphicsImageRendererContext
    ) {
        UIImage(cgImage: image).draw(in: rect)
    }
}

extension FilmRenderer {
    /// 필름 랩·교체 시트용 견본: 번들 샘플 장면에 프리셋을 입힌다.
    @concurrent
    static func sample(_ preset: FilmPreset) async -> CGImage? {
        guard
            let url = Bundle.main.url(forResource: "SampleScene", withExtension: "jpg"),
            let source = CIImage(contentsOf: url)
        else { return nil }
        return context.createCGImage(apply(preset, to: source), from: source.extent)
    }
}

extension FilmRenderer {
    /// 앨범 사진 현상. 찍은 날짜는 EXIF DateTimeOriginal 에서 읽는다.
    @concurrent
    static func developImported(
        _ data: Data, preset: FilmPreset, ratio: AspectRatio
    ) async throws -> (image: CGImage, capturedAt: Date?) {
        guard let photo = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
            throw RenderError.failed
        }
        let image = try await develop(photo, preset: preset, ratio: ratio)
        let exif = photo.properties[kCGImagePropertyExifDictionary as String] as? [String: Any]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        let capturedAt = (exif?[kCGImagePropertyExifDateTimeOriginal as String] as? String)
            .flatMap(formatter.date(from:))
        return (image, capturedAt)
    }
}
