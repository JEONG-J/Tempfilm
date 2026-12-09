import ProjectDescription

// 서명 팀은 저장소에 박지 않는다. 시뮬레이터 빌드는 팀 없이 되고,
// 실기기·아카이브는 `TUIST_DEVELOPMENT_TEAM=<팀 ID> make generate` 로 넣는다.
let developmentTeam = Environment.developmentTeam.getString(default: "")

let project = Project(
    name: "TempFilm",
    options: .options(
        defaultKnownRegions: ["ko", "Base"],
        developmentRegion: "ko"
    ),
    settings: .settings(
        base: [
            "SWIFT_VERSION": "6.0",
            "MARKETING_VERSION": "1.0.0",
            "CURRENT_PROJECT_VERSION": "1",
            "DEVELOPMENT_TEAM": .string(developmentTeam),
            "CODE_SIGN_STYLE": "Automatic",
            "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
            "STRING_CATALOG_GENERATE_SYMBOLS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "TempFilm",
            destinations: [.iPhone],
            product: .app,
            bundleId: "com.app.tempfilm",
            deploymentTargets: .iOS("26.0"),
            infoPlist: .extendingDefault(
                with: [
                    "CFBundleDisplayName": "온도필름",
                    "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                    "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                    "UILaunchScreen": [:],
                    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
                    "NSCameraUsageDescription":
                        "필름 카메라로 사진을 찍으려면 카메라 접근이 필요해요.",
                    "NSLocationWhenInUseUsageDescription":
                        "촬영한 곳의 동네 이름과 기온·날씨를 필름 프레임 하단에 각인하기 위해 위치를 사용해요.",
                    // 저장만 하므로 전체 접근 키(NSPhotoLibraryUsageDescription)는 두지 않는다.
                    // 앨범 가져오기는 PhotosPicker 라 권한이 필요 없다.
                    "NSPhotoLibraryAddUsageDescription":
                        "현상한 컷을 사진 앱에 저장하기 위해 필요해요.",
                ]
            ),
            buildableFolders: ["Sources", "Resources"],
            entitlements: .file(path: "TempFilm.entitlements"),
            settings: .settings(configurations: [
                // 개발 중 deprecated API 사용을 에러로 막는다. Release 에는 넣지 않는다.
                .debug(name: .debug, settings: [
                    "OTHER_SWIFT_FLAGS": "$(inherited) -Werror DeprecatedDeclaration",
                ]),
                // 시뮬레이터용 가짜 카메라 장면은 디버그 빌드에만 넣는다.
                .release(name: .release, settings: [
                    "EXCLUDED_SOURCE_FILE_NAMES": "MockScene-*.jpg",
                ]),
            ])
        ),
        .target(
            name: "TempFilmTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "com.app.tempfilm.tests",
            deploymentTargets: .iOS("26.0"),
            infoPlist: .default,
            buildableFolders: ["Tests"],
            dependencies: [.target(name: "TempFilm")]
        ),
    ]
)
