// swift-tools-version:6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.
//
// GRDB-libSQL fork: Links GRDB against libSQL's sqlite3.c amalgamation instead of system SQLite.
// This gives GRDB full access to libSQL extensions (vectors, DiskANN) while preserving
// GRDB's type-safe API, DatabaseMigrator, GRDBQuery, and ValueObservation.
//
// See ADR-0013 in the GraphNotes Linear project for rationale.

import Foundation
import PackageDescription

var swiftSettings: [SwiftSetting] = [
    .define("SQLITE_ENABLE_FTS5"),
    // SQLITE_ENABLE_SNAPSHOT disabled — libSQL's custom WAL doesn't support standard snapshots.
    .define("SQLITE_DISABLE_SNAPSHOT"),
    .define("SQLITE_ENABLE_PREUPDATE_HOOK"),
]
var cSettings: [CSetting] = [
    .define("GRDB_SQLITE_ENABLE_PREUPDATE_HOOK"),
]
var dependencies: [PackageDescription.Package.Dependency] = []

let package = Package(
    name: "GRDB",
    defaultLocalization: "en", // for tests
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15),
        .tvOS(.v13),
        .watchOS(.v7),
    ],
    products: [
        .library(name: "GRDB", targets: ["GRDB"]),
        .library(name: "GRDB-dynamic", type: .dynamic, targets: ["GRDB"]),
    ],
    dependencies: dependencies,
    targets: [
        // libSQL amalgamation compiled from source (replaces system SQLite)
        // Named "GRDBSQLite" so GRDB's `import GRDBSQLite` works unchanged.
        .target(
            name: "GRDBSQLite",
            path: "Sources/GRDBSQLite",
            sources: ["sqlite3.c"],
            publicHeadersPath: "include",
            cSettings: [
                // Core features
                .define("SQLITE_ENABLE_FTS5"),
                .define("SQLITE_ENABLE_FTS4"),
                .define("SQLITE_ENABLE_RTREE"),
                .define("SQLITE_ENABLE_GEOPOLY"),
                .define("SQLITE_ENABLE_SESSION"),
                .define("SQLITE_ENABLE_PREUPDATE_HOOK"),
                .define("SQLITE_ENABLE_COLUMN_METADATA"),
                // SQLITE_ENABLE_SNAPSHOT disabled — libSQL's custom WAL
                // implementation has a different struct layout that doesn't
                // support the standard sqlite3_snapshot APIs.
                // .define("SQLITE_ENABLE_SNAPSHOT"),
                .define("SQLITE_ENABLE_JSON1"),
                // Performance
                .define("SQLITE_MAX_VARIABLE_NUMBER", to: "250000"),
                .define("SQLITE_THREADSAFE", to: "2"),
                // Suppress harmless warnings
                .unsafeFlags(["-w"]),
            ]
        ),
        .target(
            name: "GRDB",
            dependencies: [
                .target(name: "GRDBSQLite"),
            ],
            path: "GRDB",
            resources: [.copy("PrivacyInfo.xcprivacy")],
            cSettings: cSettings,
            swiftSettings: swiftSettings),
        .testTarget(
            name: "GRDBTests",
            dependencies: ["GRDB"],
            path: "Tests",
            exclude: [
                "CocoaPods",
                "Crash",
                "CustomSQLite",
                "GRDBManualInstall",
                "GRDBTests/getThreadsCount.c",
                "Info.plist",
                "Performance",
                "SPM",
                "Swift6Migration",
                "generatePerformanceReport.rb",
                "parsePerformanceTests.rb",
            ],
            resources: [
                .copy("GRDBTests/Betty.jpeg"),
                .copy("GRDBTests/InflectionsTests.json"),
                .copy("GRDBTests/Issue1383.sqlite"),
                .copy("GRDBTests/db.SQLCipher3"),
            ],
            cSettings: cSettings,
            swiftSettings: swiftSettings + [
                // Tests still use the Swift 5 language mode.
                .swiftLanguageMode(.v5),
                .enableUpcomingFeature("InferSendableFromCaptures"),
                .enableUpcomingFeature("GlobalActorIsolatedTypesUsability"),
            ])
    ],
    swiftLanguageModes: [.v6]
)
