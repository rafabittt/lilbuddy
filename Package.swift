// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LilBuddy",
    platforms: [.macOS(.v13)],
    dependencies: [
        // Atualização automática dentro do app (fora da App Store).
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.0"),
    ],
    targets: [
        // Regras sem interface (pausa por CPU, pedido de estrela), com testes.
        .target(name: "LilBuddyCore", path: "Sources/LilBuddyCore"),
        .executableTarget(
            name: "LilBuddy",
            dependencies: ["LilBuddyCore", .product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/LilBuddy",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("ServiceManagement"),
                // Sparkle.framework fica em LilBuddy.app/Contents/Frameworks (o build.sh copia).
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"]),
            ]
        ),
        .testTarget(name: "LilBuddyCoreTests", dependencies: ["LilBuddyCore"], path: "Tests/LilBuddyCoreTests"),
    ]
)
