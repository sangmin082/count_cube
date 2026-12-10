// swift-tools-version:5.9
// 게임 엔진만 묶은 패키지 — Mac 없이(리눅스/CI) `swift test`로 문제 생성과 순위 규칙을 검증한다.
// 앱 타깃은 CountCube.xcodeproj가 같은 소스를 직접 컴파일한다.
import PackageDescription

let package = Package(
    name: "CountCubeCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "CountCubeCore", targets: ["CountCubeCore"]),
    ],
    targets: [
        .target(
            name: "CountCubeCore",
            path: "CountCube",
            exclude: ["App", "Views", "Online", "Assets.xcassets", "Info.plist", "PrivacyInfo.xcprivacy",
                      "InfoPlist.xcstrings", "Localizable.xcstrings"],
            sources: ["Engine"]
        ),
        .testTarget(
            name: "CountCubeCoreTests",
            dependencies: ["CountCubeCore"],
            path: "Tests/CountCubeCoreTests"
        ),
    ]
)
