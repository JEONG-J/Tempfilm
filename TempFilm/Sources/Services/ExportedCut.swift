//
//  ExportedCut.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import CoreTransferable
import UniformTypeIdentifiers

/// 공유 시트에 넘기는 컷. 공유를 고를 때 JPEG 를 만든다.
struct ExportedCut: Transferable {
    let fileURL: URL
    let info: CutInfo
    let layout: FilmRenderer.ExportLayout

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .jpeg) { cut in
            try await FilmRenderer.export(fileURL: cut.fileURL, info: cut.info, layout: cut.layout)
        }
        .suggestedFileName("TempFilm.jpg")
    }
}
