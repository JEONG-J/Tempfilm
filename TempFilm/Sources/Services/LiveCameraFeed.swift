//
//  LiveCameraFeed.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import AVFoundation
import CoreImage
import Synchronization

/// AVCaptureSession 기반 실기기 카메라. 세션 설정·시작은 전용 큐에서만 한다.
final class LiveCameraFeed: NSObject, CameraFeed, @unchecked Sendable {
    // MARK: - Property

    private let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "TempFilm.camera.session")
    private let videoQueue = DispatchQueue(label: "TempFilm.camera.video")
    private let frames = Mutex<FrameStore?>(nil)
    private let pendingPhoto = Mutex<CheckedContinuation<CIImage, any Error>?>(nil)
    /// `sessionQueue` 에서만 읽고 쓴다.
    private var isConfigured = false
    /// `sessionQueue` 에서만 읽고 쓴다.
    private var device: AVCaptureDevice?
    private var subjectAreaObserver: (any NSObjectProtocol)?

    // MARK: - Function

    func start(frames store: FrameStore) async -> CameraStatus {
        frames.withLock { $0 = store }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else { return .unauthorized }
        default:
            return .unauthorized
        }
        return await withCheckedContinuation { continuation in
            sessionQueue.async { [self] in
                if !isConfigured { isConfigured = configure() }
                guard isConfigured else { return continuation.resume(returning: .failed) }
                if !session.isRunning { session.startRunning() }
                continuation.resume(returning: .running)
            }
        }
    }

    func stop() async {
        sessionQueue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    func capturePhoto(flash: Bool) async throws -> CIImage {
        try await withCheckedThrowingContinuation { continuation in
            pendingPhoto.withLock { $0 = continuation }
            sessionQueue.async { [self] in
                let settings = AVCapturePhotoSettings()
                if photoOutput.supportedFlashModes.contains(.on) {
                    settings.flashMode = flash ? .on : .off
                }
                photoOutput.connection(with: .video)?.videoRotationAngle = 90
                photoOutput.capturePhoto(with: settings, delegate: self)
            }
        }
    }

    func maxZoomFactor() async -> CGFloat {
        await onSessionQueue { self.device?.maxAvailableVideoZoomFactor ?? 1 }
    }

    func setZoom(_ factor: CGFloat) async -> CGFloat {
        await onSessionQueue {
            guard let device = self.device else { return 1 }
            guard (try? device.lockForConfiguration()) != nil else {
                return device.videoZoomFactor
            }
            defer { device.unlockForConfiguration() }
            device.videoZoomFactor = min(
                max(factor, device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor
            )
            return device.videoZoomFactor
        }
    }

    func focus(at devicePoint: CGPoint) async {
        await onSessionQueue {
            guard let device = self.device, (try? device.lockForConfiguration()) != nil else {
                return
            }
            defer { device.unlockForConfiguration() }
            if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(.autoFocus) {
                device.focusPointOfInterest = devicePoint
                device.focusMode = .autoFocus
            }
            if device.isExposurePointOfInterestSupported,
               device.isExposureModeSupported(.autoExpose) {
                device.exposurePointOfInterest = devicePoint
                device.exposureMode = .autoExpose
            }
            device.isSubjectAreaChangeMonitoringEnabled = true
        }
    }

    private func onSessionQueue<T: Sendable>(_ work: @escaping @Sendable () -> T) async -> T {
        await withCheckedContinuation { continuation in
            sessionQueue.async { continuation.resume(returning: work()) }
        }
    }

    /// 장면이 크게 바뀌면 가운데 연속 초점·노출로 돌아간다. `sessionQueue` 에서 부른다.
    private func resetFocus() {
        guard let device, (try? device.lockForConfiguration()) != nil else { return }
        defer { device.unlockForConfiguration() }
        let center = CGPoint(x: 0.5, y: 0.5)
        if device.isFocusPointOfInterestSupported,
           device.isFocusModeSupported(.continuousAutoFocus) {
            device.focusPointOfInterest = center
            device.focusMode = .continuousAutoFocus
        }
        if device.isExposurePointOfInterestSupported,
           device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposurePointOfInterest = center
            device.exposureMode = .continuousAutoExposure
        }
        device.isSubjectAreaChangeMonitoringEnabled = false
    }

    private func configure() -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard
            let device = AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video, position: .back
            ),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input),
            session.canAddOutput(photoOutput),
            session.canAddOutput(videoOutput)
        else { return false }
        session.addInput(input)
        session.addOutput(photoOutput)
        session.addOutput(videoOutput)
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        ]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
        // 세로 고정 앱이라 프리뷰 프레임을 세로로 돌려 받는다.
        videoOutput.connection(with: .video)?.videoRotationAngle = 90
        self.device = device
        // 이 feed 는 앱이 켜져 있는 동안 살아 있어 옵저버를 해제하지 않는다.
        subjectAreaObserver = NotificationCenter.default.addObserver(
            forName: AVCaptureDevice.subjectAreaDidChangeNotification, object: device, queue: nil
        ) { [weak self] _ in
            guard let self else { return }
            sessionQueue.async { self.resetFocus() }
        }
        return true
    }
}

extension LiveCameraFeed: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let buffer = sampleBuffer.imageBuffer else { return }
        frames.withLock { $0 }?.update(CIImage(cvPixelBuffer: buffer))
    }
}

extension LiveCameraFeed: AVCapturePhotoCaptureDelegate {
    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: (any Error)?
    ) {
        let continuation = pendingPhoto.withLock { pending in
            defer { pending = nil }
            return pending
        }
        if let error { return continuation?.resume(throwing: error) ?? () }
        guard
            let data = photo.fileDataRepresentation(),
            let image = CIImage(data: data, options: [.applyOrientationProperty: true])
        else { return continuation?.resume(throwing: FilmRenderer.RenderError.failed) ?? () }
        continuation?.resume(returning: image)
    }
}
