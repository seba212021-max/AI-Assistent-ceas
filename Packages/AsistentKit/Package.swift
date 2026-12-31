// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "AsistentKit",
    platforms: [.watchOS("26.0"), .iOS("26.0"), .macOS(.v14)],
    products: [.library(name: "AsistentCore", targets: ["AsistentCore"])],
    targets: [
        .target(name: "CSQLite", cSettings: [
            .define("SQLITE_ENABLE_FTS5"), .define("SQLITE_DQS", to: "0"), .define("SQLITE_THREADSAFE", to: "1"),
            .define("SQLITE_DEFAULT_MEMSTATUS", to: "0"), .define("SQLITE_OMIT_LOAD_EXTENSION"), .define("SQLITE_OMIT_DEPRECATED"),
            .define("SQLITE_OMIT_SHARED_CACHE"), .define("SQLITE_TEMP_STORE", to: "2"), .define("HAVE_USLEEP", to: "1"),
            .unsafeFlags(["-w"]),
        ]),
        .systemLibrary(name: "CZlib"),
        .target(name: "AsistentCore", dependencies: ["CSQLite", "CZlib"]),
        .executableTarget(name: "asistent-tool", dependencies: ["AsistentCore"]),
        .testTarget(name: "AsistentCoreTests", dependencies: ["AsistentCore"], resources: [.copy("Date")]),
    ],
    swiftLanguageModes: [.v5]
)
