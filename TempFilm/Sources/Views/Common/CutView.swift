//
//  CutView.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 저장된 컷. `info` 가 있으면 프레임·각인을 입혀(FilmRenderer) 보여 주고, 없으면 사진만 보여 준다.
struct CutView: View {
    // MARK: - Property

    let fileURL: URL
    var info: CutInfo?
    var maxPixel: CGFloat = 900

    @State private var image: CGImage?

    private struct Request: Equatable {
        let fileURL: URL
        let info: CutInfo?
    }

    // MARK: - Body

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: info == nil ? .fill : .fit)
            } else {
                Rectangle()
                    .fill(Color.surfaceCell)
                    .aspectRatio(info == nil ? nil : 0.8, contentMode: .fit)
            }
        }
        .task(id: Request(fileURL: fileURL, info: info)) {
            image = await Self.render(fileURL: fileURL, info: info, maxPixel: maxPixel)
        }
    }

    // MARK: - Function

    @concurrent
    private static func render(fileURL: URL, info: CutInfo?, maxPixel: CGFloat) async -> CGImage? {
        guard let photo = FilmRenderer.loadImage(at: fileURL, maxPixel: maxPixel) else {
            return nil
        }
        guard let info else { return photo }
        return FilmRenderer.framed(photo, info: info, style: info.frame)
    }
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
            .task(id: preset) { image = await FilmRenderer.sample(preset) }
            .accessibilityHidden(true)
    }
}
