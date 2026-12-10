//
//  PhotoLibrary.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import Photos

/// 사진 앱 저장(추가 전용 권한)
enum PhotoLibrary {
    enum SaveError: Error {
        case denied
    }

    /// 설정 화면 권한 표시: (허용 여부, 문구)
    static var permission: (isGranted: Bool, label: String) {
        switch PHPhotoLibrary.authorizationStatus(for: .addOnly) {
        case .authorized, .limited: (true, "허용")
        case .notDetermined: (false, "저장할 때 물어봐요")
        default: (false, "꺼짐")
        }
    }

    /// 사용자가 추가 권한을 거부했거나 제한된 상태. 이때는 다시 묻지 않는다.
    static var isDenied: Bool {
        switch PHPhotoLibrary.authorizationStatus(for: .addOnly) {
        case .denied, .restricted: true
        default: false
        }
    }

    static func save(_ jpeg: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw SaveError.denied }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: jpeg, options: nil)
        }
    }
}
