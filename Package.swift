// swift-tools-version:6.0
import PackageDescription

let package = Package(
  name: "swift-motion-learning",
  defaultLocalization: "en",
  platforms: [
    .iOS(.v18), .watchOS(.v11),
  ],
  products: [
    .library(
      name: "MotionLearning",
      targets: ["MotionLearning"]
    ),
    .library(
      name: "MotionRecorder",
      targets: ["MotionRecorder"]
    ),
    .library(
      name: "MotionWorkout",
      targets: ["MotionWorkout"]
    ),
  ],
  dependencies: [],
  targets: [
    .target(
      name: "MotionLearning",
      dependencies: ["MotionRecorder"],
      resources: [.process("UI/Resources"), .process("Data/Repository/CoreML")]
    ),
    .target(
      name: "MotionRecorder",
      dependencies: []
    ),
    .target(
      name: "MotionWorkout",
      dependencies: ["MotionRecorder"],
    ),
  ]
)
