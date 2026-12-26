// swift-tools-version:5.9
// 게임 엔진만 묶은 패키지 — Mac 없이(리눅스/CI) `swift test`로 성장·경기 규칙을 검증한다.
// 앱 타깃은 ProGamer.xcodeproj가 같은 소스를 직접 컴파일한다.
import PackageDescription

let package = Package(
    name: "ProGamerCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ProGamerCore", targets: ["ProGamerCore"]),
    ],
    targets: [
        .target(
            name: "ProGamerCore",
            path: "ProGamer",
            exclude: ["App", "Views", "Monetization", "Fonts", "Assets.xcassets", "Info.plist", "PrivacyInfo.xcprivacy"],
            sources: ["Engine"]
        ),
        .testTarget(
            name: "ProGamerCoreTests",
            dependencies: ["ProGamerCore"],
            path: "Tests/ProGamerCoreTests"
        ),
    ]
)
