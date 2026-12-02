// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
  name: "ComicInfoLocal",
  platforms: [
    .macOS(.v27),
    .iOS(.v27),
  ],
  products: [
    .library(
      name: "ComicInfoLocal",
      targets: ["ComicInfoLocal"]
    )
  ],
  dependencies: [
    .package(url: "https://github.com/veganstraightedge/ComicInfo.swift.git", from: "1.12.0"),
    .package(url: "https://github.com/veganstraightedge/ComicInfoComicVine.swift.git", from: "0.3.0"),
    .package(url: "https://github.com/veganstraightedge/ComicInfoGrandComicsDatabase.swift.git", from: "0.3.0"),
    .package(url: "https://github.com/veganstraightedge/ComicInfoMetron.swift.git", from: "0.3.0"),
    .package(url: "https://github.com/jpsim/Yams.git", from: "6.3.0"),
  ],
  targets: [
    .target(
      name: "ComicInfoLocal",
      dependencies: [
        .product(name: "ComicInfo", package: "ComicInfo.swift"),
        .product(name: "ComicInfoComicVine", package: "ComicInfoComicVine.swift"),
        .product(name: "ComicInfoGrandComicsDatabase", package: "ComicInfoGrandComicsDatabase.swift"),
        .product(name: "ComicInfoMetron", package: "ComicInfoMetron.swift"),
        .product(name: "Yams", package: "Yams"),
      ]
    ),
    .testTarget(
      name: "ComicInfoLocalTests",
      dependencies: ["ComicInfoLocal"],
      resources: [.copy("Fixtures")]
    ),
  ]
)
