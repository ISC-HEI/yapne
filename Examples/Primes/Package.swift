// swift-tools-version: 6.3
import PackageDescription

let package = Package(
  name: "Primes",
  products: [
    .executable(name: "primes", targets: ["primes"]),
  ],
  dependencies: [
    .package(path: "../.."),
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.0"),
  ],
  targets: [
    .executableTarget(
      name: "primes",
      dependencies: [
        .product(name: "Petri", package: "Petri"),
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ]),
  ])
