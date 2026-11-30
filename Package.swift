// swift-tools-version: 6.3
import PackageDescription

let package = Package(
  name: "Petri",
  products: [
    .library(name: "Petri", targets: ["Petri"]),
  ],
  dependencies: [
    .package(url: "https://github.com/apple/swift-algorithms", from: "1.2.0"),
  ],
  targets: [
    .target(
      name: "Petri",
      dependencies: [
        .product(name: "Algorithms", package: "swift-algorithms"),
      ]),
    .testTarget(
      name: "PetriTests",
      dependencies: [
        .target(name: "Petri"),
      ]),
  ])
