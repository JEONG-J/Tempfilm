//
//  Shot.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreGraphics
import Foundation
import SwiftData

/// 현상한 컷. 파일은 필터만 적용한 JPEG(프레임 없음)이고 프레임은 표시·내보내기 때 입힌다.
@Model
final class Shot {
    var id = UUID()
    var createdAt: Date
    var fileName: String
    var preset: FilmPreset
    var frame: FrameStyle
    var memo: String
    var neighborhood: String?
    var temperatureC: Double?
    var condition: SkyCondition?
    var moodTag: MoodTag?

    init(info: CutInfo, fileName: String) {
        createdAt = info.createdAt
        self.fileName = fileName
        preset = info.preset
        frame = info.frame
        memo = info.memo
        neighborhood = info.neighborhood
        temperatureC = info.temperatureC
        condition = info.condition
        moodTag = info.moodTag
    }

    var info: CutInfo {
        CutInfo(
            createdAt: createdAt, preset: preset, frame: frame, memo: memo,
            neighborhood: neighborhood, temperatureC: temperatureC,
            condition: condition, moodTag: moodTag
        )
    }

    var fileURL: URL { Self.directory.appending(path: fileName) }
}

extension Shot {
    static let directory = URL.applicationSupportDirectory
        .appending(path: "Shots", directoryHint: .isDirectory)

    /// 현상한 이미지를 JPEG 로 쓰고 파일 이름을 돌려준다.
    @concurrent
    static func writeFile(_ image: CGImage) async throws -> String {
        guard let data = FilmRenderer.jpegData(image) else {
            throw FilmRenderer.RenderError.failed
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let name = UUID().uuidString + ".jpg"
        try data.write(to: directory.appending(path: name), options: .atomic)
        return name
    }

    func deleteFile() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
