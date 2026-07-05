// swift-tools-version:6.0
import PackageDescription

let package = Package(
  name: "swift-motion-learning",
  defaultLocalization: "en",
  platforms: [
    .macOS(.v15), .iOS(.v18), .watchOS(.v11),
  ],
  products: [
    .library(
      name: "MotionLearning",
      targets: ["MotionLearning"]
    ),
    .library(
      name: "Motion",
      targets: ["Motion"]
    ),
    .library(
      name: "MotionLearningWorkout",
      targets: ["MotionLearningWorkout"]
    ),
  ],
  dependencies: [],
  targets: [
    .target(
      name: "MotionLearning",
      dependencies: ["Motion"],
      resources: [
        .process("UI/Resources"),
        .copy("PrivacyInfo.xcprivacy"),
      ]
    ),
    .target(
      name: "Motion",
      dependencies: [],
      resources: [.copy("PrivacyInfo.xcprivacy")]
    ),
    .target(
      name: "MotionLearningWorkout",
      dependencies: ["Motion"],
      resources: [.copy("PrivacyInfo.xcprivacy")]
    ),
    .testTarget(
      name: "MotionLearningTests",
      dependencies: ["Motion", "MotionLearning"]
    ),
  ]
)
