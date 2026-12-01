// swift-tools-version: 6.3
import PackageDescription

let package = Package(
  name: "Philosophers",
  platforms: [
    .macOS(.v13),
  ],
  products: [
    .executable(name: "philosophers", targets: ["philosophers"]),
  ],
  dependencies: [
    .package(path: "../.."),
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.0"),
  ],
  targets: [
    .executableTarget(
      name: "philosophers",
      dependencies: [
        .product(name: "Petri", package: "yapne"),
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ]),
  ])
