//
//  FilmPreviewView.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreImage
import MetalKit
import SwiftUI

/// 최신 프리뷰 프레임에 필름 효과를 입혀 Metal 로 그린다. 뷰 비율에 맞춰 가운데를 채운다.
struct FilmPreviewView: UIViewRepresentable {
    let frames: FrameStore
    let preset: FilmPreset

    func makeCoordinator() -> Renderer {
        Renderer(frames: frames)
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: context.coordinator.device)
        view.framebufferOnly = false
        view.colorPixelFormat = .bgra8Unorm
        view.preferredFramesPerSecond = 30
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.preset = preset
    }

    static func dismantleUIView(_ view: MTKView, coordinator: Renderer) {
        view.isPaused = true
    }

    final class Renderer: NSObject, MTKViewDelegate {
        let device = MTLCreateSystemDefaultDevice()
        var preset = FilmPreset.warmDaylight
        private let frames: FrameStore
        private let queue: MTLCommandQueue?
        private let context: CIContext?
        private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

        init(frames: FrameStore) {
            self.frames = frames
            queue = device?.makeCommandQueue()
            context = device.map {
                // 저장본과 같은 sRGB 작업 공간(FilmRenderer.context 참고)
                CIContext(mtlDevice: $0, options: [
                    .workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                    .cacheIntermediates: false,
                ])
            }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard
                let frame = frames.current,
                let context,
                let drawable = view.currentDrawable,
                let buffer = queue?.makeCommandBuffer()
            else { return }
            let size = view.drawableSize
            let scale = max(size.width / frame.extent.width, size.height / frame.extent.height)
            let scaled = frame.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            let visible = CGRect(
                x: scaled.extent.midX - size.width / 2, y: scaled.extent.midY - size.height / 2,
                width: size.width, height: size.height
            )
            // 보이는 영역만 잘라 필터를 건다. 저장본(비율 자르기 → 필터)과 비네트 위치가 같다.
            let cropped = scaled.cropped(to: visible)
                .transformed(by: CGAffineTransform(translationX: -visible.minX, y: -visible.minY))
            let image = FilmRenderer.apply(preset, to: cropped)
            context.render(
                image, to: drawable.texture, commandBuffer: buffer,
                bounds: CGRect(origin: .zero, size: size), colorSpace: colorSpace
            )
            buffer.present(drawable)
            buffer.commit()
        }
    }
}
