//
//  RootView.swift
//  TempFilm
//
//  Created by euijjang97 on 12/7/26.
//

import SwiftData
import SwiftUI

enum AppTab: String, Hashable {
    case camera
    case darkroom
    case lab
}

/// 탭(카메라 / 현상소 / 필름 랩) + 하단 액세서리 + 현상 완료 프리뷰
struct RootView: View {
    // MARK: - Property

    @Environment(CameraEngine.self) private var camera
    @Environment(LocationWeatherService.self) private var weather
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(StorageKey.hasStarted) private var hasStarted = false
    @AppStorage(StorageKey.coachStep) private var coachStep = CoachStep.stamp

    @State private var selectedTab = AppTab.camera
    @State private var darkroomPath: [Shot] = []
    @State private var developedShot: Shot?
    @State private var isSwapSheetPresented = false
    @State private var isSettingsPresented = false
    #if DEBUG
    @State private var didApplyLaunch = false
    #endif

    // MARK: - Body

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("카메라", systemImage: "camera.aperture", value: .camera) {
                NavigationStack {
                    CameraScreen(
                        selectedTab: $selectedTab,
                        developedShot: $developedShot,
                        isSettingsPresented: $isSettingsPresented
                    )
                }
            }
            Tab("현상소", systemImage: "photo.stack", value: .darkroom) {
                NavigationStack(path: $darkroomPath) {
                    DarkroomScreen(selectedTab: $selectedTab)
                }
            }
            Tab("필름 랩", systemImage: "film.stack", value: .lab) {
                NavigationStack {
                    FilmLabScreen()
                }
            }
        }
        // 컷 상세는 탭 바를 숨기므로 액세서리도 같이 숨긴다(시안 04).
        .bottomAccessory(isEnabled: selectedTab != .darkroom || darkroomPath.isEmpty) {
            BottomAccessory { isSwapSheetPresented = true }
        }
        .sheet(isPresented: $isSwapSheetPresented) { FilmSwapSheet() }
        .sheet(isPresented: $isSettingsPresented) { SettingsSheet() }
        .overlay {
            if let shot = developedShot {
                ResultPreview(shot: shot) { developedShot = nil }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: developedShot == nil)
        .overlay {
            if !hasStarted {
                WelcomeCard(onStart: start)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: hasStarted)
        .background(Color.ink.ignoresSafeArea())
        .onChange(of: isSwapSheetPresented) { _, isPresented in
            if isPresented, coachStep == .film { coachStep = .done }
        }
        .task(id: hasStarted) { await prepare() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, hasStarted { Task { await weather.refresh() } }
        }
    }

    // MARK: - Function

    /// 권한 순서: 카메라 → 위치. 알림 응답이 끝날 때까지 카드를 그대로 둔다.
    private func start() async {
        await camera.start()
        await weather.refresh()
        hasStarted = true
    }

    private func prepare() async {
        #if DEBUG
        // 시작 카드를 지나 다시 불려도 실행 인자는 한 번만 적용한다.
        if !didApplyLaunch {
            didApplyLaunch = true
            await applyLaunch()
        }
        #endif
        guard hasStarted else { return }
        await weather.refresh()
    }

    #if DEBUG
    private func applyLaunch() async {
        let launch = await DebugLaunch.apply(to: modelContext)
        selectedTab = launch.tab ?? selectedTab
        darkroomPath = launch.detail.map { [$0] } ?? []
        developedShot = launch.result
        isSwapSheetPresented = launch.showsSwapSheet
        isSettingsPresented = launch.showsSettings
    }
    #endif
}

private extension View {
    @ViewBuilder
    func bottomAccessory(isEnabled: Bool, @ViewBuilder content: () -> some View) -> some View {
        if #available(iOS 26.1, *) {
            tabViewBottomAccessory(isEnabled: isEnabled, content: content)
        } else {
            // shortcut: iOS 26.0 은 액세서리를 숨길 API 가 없어 컷 상세에도 남는다, 26.1 이 최소 버전이 되면 분기 삭제.
            tabViewBottomAccessory(content: content)
        }
    }
}
