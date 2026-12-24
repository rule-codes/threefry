// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "threefry",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [.library(name: "Threefry", targets: ["Threefry"])],
    dependencies: [
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(url: "https://github.com/rule-codes/rational", branch: "main"),
    ],
    targets: [
        .target(
            name: "Threefry",
            dependencies: [
                .product(name: "Random", package: "random"),
                .product(name: "Rational", package: "rational"),
            ]
        ),
        .testTarget(
            name: "Threefry Tests",
            dependencies: [
                .target(name: "Threefry"),
                .product(name: "Random Test Support", package: "random"),
                .product(name: "Rational", package: "rational"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
