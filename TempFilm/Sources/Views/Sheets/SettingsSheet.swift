//
//  SettingsSheet.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftUI

/// 설정: 위치·날씨 → 권한 → 저장 → 날씨 데이터 출처 → 개인정보 처리방침 → 버전
struct SettingsSheet: View {
    // MARK: - Property

    @Environment(CameraEngine.self) private var camera
    @Environment(LocationWeatherService.self) private var weather
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(StorageKey.autoSave) private var autoSave = true
    @AppStorage(StorageKey.stampsNeighborhood) private var stampsNeighborhood = true
    @AppStorage(StorageKey.coachStep) private var coachStep = CoachStep.stamp
    @State private var attribution: (mark: URL?, legal: URL)?
    @State private var isRefreshing = false

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        return "온도필름 \(short) (\(build))"
    }

    private static let versionID = "version"

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    Section("위치·날씨") {
                        LabeledContent {
                            Text(locationText)
                        } label: {
                            infoLabel("현재 위치", symbol: "location")
                        }
                        LabeledContent {
                            Text(weatherText)
                        } label: {
                            infoLabel("날씨", symbol: weather.snapshot?.symbol ?? "cloud")
                        }
                        Button {
                            Task {
                                isRefreshing = true
                                await weather.refresh(force: true)
                                isRefreshing = false
                            }
                        } label: {
                            Label(
                                isRefreshing ? "새로고침 중" : "지금 새로고침",
                                systemImage: "arrow.clockwise"
                            )
                            .foregroundStyle(Color.amber)
                        }
                        .disabled(isRefreshing)
                    }

                    Section {
                        Toggle(isOn: $stampsNeighborhood) {
                            infoLabel("동네 이름 각인", symbol: "mappin.and.ellipse")
                        }
                    } header: {
                        Text("각인")
                    } footer: {
                        Text("끄면 기온·날씨·날짜만 새겨요. 이미 찍은 컷에도 바로 적용되고, 다시 켜면 동네가 돌아와요. 사진 앱에 이미 저장했거나 공유한 사진은 바뀌지 않아요.")
                    }

                    Section("권한") {
                        permissionRow("카메라", symbol: "camera", status: cameraPermission)
                        permissionRow("위치", symbol: "location", status: locationPermission)
                        permissionRow("사진 저장", symbol: "photo", status: PhotoLibrary.permission)
                        Button("설정 앱에서 권한 열기", systemImage: "gear") {
                            openURL(URL(string: UIApplication.openSettingsURLString)!)
                        }
                        .foregroundStyle(Color.amber)
                    }

                    Section {
                        Toggle(isOn: $autoSave) {
                            infoLabel("촬영 후 자동 저장", symbol: "square.and.arrow.down")
                        }
                    } header: {
                        Text("저장")
                    } footer: {
                        Text(autoSaveFooter)
                    }

                    Section {
                        Button {
                            coachStep = .stamp
                            dismiss()
                        } label: {
                            Label("안내 다시 보기", systemImage: "text.bubble")
                                .foregroundStyle(Color.amber)
                        }
                    } footer: {
                        Text("카메라 화면의 안내 말풍선을 처음부터 다시 보여 줘요.")
                    }

                    Section {
                        appleWeatherRow
                        Link(destination: URL(string: "https://open-meteo.com/")!) {
                            LabeledContent("Open-Meteo", value: "CC BY 4.0")
                        }
                    } header: {
                        Text("날씨 데이터 출처")
                    } footer: {
                        Text("WeatherKit을 쓸 수 없을 때 Open-Meteo로 대신해요.")
                    }

                    Section {
                        Link(destination: URL(string: "https://uttermost-gasoline-ce6.notion.site/"
                             + "432874e7a8dd80cab09cc244423efe2b")!) {
                            Label("개인정보 처리방침", systemImage: "hand.raised")
                                .foregroundStyle(Color.amber)
                        }
                    }

                    Section {
                        Text(version)
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity)
                            .id(Self.versionID)
                    }
                }
                .task {
                    #if DEBUG
                    // 디버그 캡처용(-scrollToBottom): Form 은 defaultScrollAnchor 를 따르지 않는다.
                    if ProcessInfo.processInfo.arguments.contains("-scrollToBottom") {
                        proxy.scrollTo(Self.versionID, anchor: .bottom)
                    }
                    #endif
                }
            }
            .formStyle(.grouped)
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
        .task { attribution = await weather.attribution() }
    }

    private var appleWeatherRow: some View {
        Link(destination: attribution?.legal
             ?? URL(string: "https://weatherkit.apple.com/legal-attribution.html")!) {
            LabeledContent {
                Text("법적 고지")
            } label: {
                if let mark = attribution?.mark {
                    AsyncImage(url: mark) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        Text("Apple 날씨")
                    }
                    .frame(height: 16)
                    .accessibilityLabel("Apple 날씨")
                } else {
                    infoLabel("Apple 날씨", symbol: "cloud.sun")
                }
            }
        }
    }

    // MARK: - Function

    private var autoSaveFooter: String {
        if !autoSave { return "끄면 결과 화면에서 직접 저장할 때만 사진 앱에 넣어요." }
        if PhotoLibrary.isDenied {
            return "사진 추가 권한이 꺼져 있어 자동 저장이 되지 않고 있어요. 위의 \"설정 앱에서 권한 열기\"로 허용해 주세요."
        }
        return "찍은 컷을 현상이 끝나는 대로 사진 앱에 저장해요. 처음 저장할 때 사진 추가 권한을 물어봐요."
    }

    private var locationText: String {
        switch weather.state {
        case .ready(let snapshot): snapshot.neighborhood ?? "동네 이름 없음"
        case .loading: "읽는 중"
        case .denied: "위치 꺼짐"
        case .failed: "읽지 못함"
        }
    }

    private var weatherText: String {
        guard let snapshot = weather.snapshot else { return "없음" }
        let source = switch snapshot.source {
        case .weatherKit: "Apple 날씨"
        case .openMeteo: "Open-Meteo"
        case .mock: "테스트 값"
        }
        let temperature = CutInfo.temperatureText(snapshot.temperatureC)
        return "\(temperature) \(snapshot.condition.label) · \(source)"
    }

    private var cameraPermission: (isGranted: Bool, label: String) {
        switch camera.status {
        case .running: (true, "허용")
        case .unauthorized: (false, "꺼짐")
        case .idle, .failed: (false, "확인 전")
        }
    }

    private var locationPermission: (isGranted: Bool, label: String) {
        switch weather.state {
        case .ready: (true, "허용")
        case .denied: (false, "꺼짐")
        case .loading, .failed: (false, "확인 전")
        }
    }

    /// 정보 행 라벨: 아이콘은 보조색, 글자는 기본색. 누르는 행만 amber 를 쓴다.
    private func infoLabel(_ title: String, symbol: String) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: symbol).foregroundStyle(Color.textSecondary)
        }
    }

    private func permissionRow(
        _ title: String, symbol: String, status: (isGranted: Bool, label: String)
    ) -> some View {
        LabeledContent {
            HStack(spacing: 6) {
                Circle()
                    .fill(status.isGranted ? Color.statusOn : .textTertiary)
                    .frame(width: 8, height: 8)
                Text(status.label)
            }
        } label: {
            infoLabel(title, symbol: symbol)
        }
    }
}
