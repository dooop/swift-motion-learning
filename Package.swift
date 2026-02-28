// swift-tools-version:6.0
import PackageDescription

let package = Package(
  name: "swift-motion-learning",
  defaultLocalization: "en",
  platforms: [
    .iOS(.v18), .watchOS(.v9),
  ],
  products: [
    .library(
      name: "MotionLearning",
      targets: ["MotionLearning"]
    )
  ],
  dependencies: [],
  targets: [
    .target(
      name: "MotionLearning",
      dependencies: [],
      resources: [.process("UI/Resources"), .process("Data/Repository/CoreML")]
    )
  ]
)
