// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "GhepAnhKyPDF",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(name: "GhepAnhKyPDF", targets: ["GhepAnhKyPDF"])
    ],
    targets: [
        .target(
            name: "GhepAnhKyPDF",
            path: "Sources"
        )
    ]
)
