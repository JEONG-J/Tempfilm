//
//  CutView.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 저장된 컷. `info` 가 있으면 프레임·각인을 입혀(FilmRenderer) 보여 주고, 없으면 사진만 보여 준다.
/// 이미지가 처음 들어오면 현상 라이트(덮개·채도)로 떠오른다. `develop` 을 주면 그 상태를 그대로 그린다.
struct CutView: View {
    // MARK: - Property

    let fileURL: URL
    var info: CutInfo?
    var maxPixel: CGFloat = 900
    /// 바깥에서 인화 연출(S1)을 몰 때 넘긴다. 이때는 현상 라이트를 쓰지 않는다.
    var develop: DevelopState?

    @ReducedMotion private var reducesMotion
    @State private var rendered: Rendered?
    @State private var lightProgress = 0.0

    private struct Request: Equatable {
        let fileURL: URL
        let info: CutInfo?
    }

    private struct Rendered {
        let image: CGImage
        /// 이미지 안 사진 자리(0–1)
        let photoArea: CGRect
    }

    // MARK: - Body

    var body: some View {
        Group {
            if let rendered {
                Image(decorative: rendered.image, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: info == nil ? .fill : .fit)
            } else {
                Rectangle()
                    .fill(Color.surfaceCell)
                    .aspectRatio(info == nil ? nil : 0.8, contentMode: .fit)
            }
        }
        // 이미지가 바뀌어도 수정자가 남아 있어야 진행값이 0 → 1 로 보간된다.
        .modifier(DevelopEffect(
            image: rendered?.image, photoArea: rendered?.photoArea ?? .zero,
            develop: develop, lightProgress: lightProgress, reducesMotion: reducesMotion,
            glow: .thermal(info?.temperatureC)
        ))
        .task(id: Request(fileURL: fileURL, info: info)) {
            rendered = await Self.render(fileURL: fileURL, info: info, maxPixel: maxPixel)
            guard rendered != nil, lightProgress < 1 else { return }
            withAnimation(reducesMotion ? Motion.reduced : .easeOut(duration: 0.6)) {
                lightProgress = 1
            }
        }
    }

    // MARK: - Function

    @concurrent
    private static func render(
        fileURL: URL, info: CutInfo?, maxPixel: CGFloat
    ) async -> Rendered? {
        guard let photo = FilmRenderer.loadImage(at: fileURL, maxPixel: maxPixel) else {
            return nil
        }
        guard let info else {
            return Rendered(image: photo, photoArea: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        let framed = FilmRenderer.framed(photo, info: info, style: info.frame)
        let rect = FilmRenderer.photoRect(
            photoSize: CGSize(width: photo.width, height: photo.height), style: info.frame
        )
        let width = CGFloat(framed.width)
        let height = CGFloat(framed.height)
        return Rendered(image: framed, photoArea: CGRect(
            x: rect.minX / width, y: rect.minY / height,
            width: rect.width / width, height: rect.height / height
        ))
    }
}

/// 인화 중간 상태(§6 S1-b). 사진 자리에만 걸린다.
struct DevelopState: Equatable {
    /// `undeveloped` 덮개 불투명도
    var cover: Double
    var saturation: Double
    var contrast: Double
    var brightness: Double
    var blur: Double
    /// 각인 띠 글로우(S1-c)
    var stampGlow: Double

    static let latent = DevelopState(
        cover: 1, saturation: 0, contrast: 0.6, brightness: -0.15, blur: 4, stampGlow: 0
    )
    static let developed = DevelopState(
        cover: 0, saturation: 1, contrast: 1, brightness: 0, blur: 0, stampGlow: 0
    )
}

/// 사진 자리 위에 덮개·색 보정을 얹는다. 다 현상되면 아무것도 그리지 않는다.
private struct DevelopEffect: ViewModifier, Animatable {
    let image: CGImage?
    let photoArea: CGRect
    let develop: DevelopState?
    var lightProgress: Double
    let reducesMotion: Bool
    let glow: Color

    nonisolated var animatableData: Double {
        get { lightProgress }
        set { lightProgress = newValue }
    }

    /// 현상 라이트: 덮개 1 → 0 과 채도 0 → 1. 동작 줄이기면 덮개만 걷힌다.
    private var state: DevelopState {
        if let develop { return develop }
        var state = DevelopState.developed
        state.cover = 1 - lightProgress
        state.saturation = reducesMotion ? 1 : lightProgress
        return state
    }

    func body(content: Content) -> some View {
        let state = state
        content.overlay {
            if let image, state != .developed {
                GeometryReader { proxy in
                    let size = proxy.size
                    let photo = CGRect(
                        x: photoArea.minX * size.width, y: photoArea.minY * size.height,
                        width: photoArea.width * size.width, height: photoArea.height * size.height
                    )
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .frame(width: size.width, height: size.height)
                        .offset(x: -photo.minX, y: -photo.minY)
                        .frame(width: photo.width, height: photo.height, alignment: .topLeading)
                        .clipped()
                        .saturation(state.saturation)
                        .contrast(state.contrast)
                        .brightness(state.brightness)
                        .blur(radius: state.blur, opaque: true)
                        .overlay(Color.undeveloped.opacity(state.cover))
                        .position(x: photo.midX, y: photo.midY)
                    if state.stampGlow > 0, photo.maxY < size.height - 1 {
                        Rectangle()
                            .fill(glow.opacity(0.35 * state.stampGlow))
                            .blur(radius: 6)
                            .frame(width: size.width, height: size.height - photo.maxY)
                            .position(x: size.width / 2, y: (photo.maxY + size.height) / 2)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }
}

/// 견본은 프리셋마다 한 번만 만들어 다시 쓴다.
@MainActor
private enum SampleCache {
    static var images: [FilmPreset: CGImage] = [:]
}

/// 프리셋 견본(샘플 장면 + 실제 필터)
struct PresetSampleView: View {
    let preset: FilmPreset
    @State private var image: CGImage?

    var body: some View {
        Rectangle()
            .fill(LinearGradient(colors: preset.swatch, startPoint: .topLeading,
                                 endPoint: .bottomTrailing))
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipped()
            .task(id: preset) {
                if let cached = SampleCache.images[preset] {
                    image = cached
                    return
                }
                image = await FilmRenderer.sample(preset)
                SampleCache.images[preset] = image
            }
            .accessibilityHidden(true)
    }
}
