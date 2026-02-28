# swift-motion-learning

MotionLearning is a Swift Package that records device motion data, predicts skating-related labels with a Core ML model, stores sessions in Core Data, and provides SwiftUI views to review, relabel, and export captured sessions.

## Features

- Real-time recording with `CMMotionManager` (50 Hz, 1-second windows)
- On-device inference via `SkateClassifier.mlmodel`
- Session persistence with Core Data
- Session history and detail views with Charts
- Manual relabeling workflow for windows and push markers
- CSV export for each `MotionData` window
- Optional watch communication via `WatchConnectivity`

## Requirements

- Xcode 16+
- Swift 6
- iOS 18+
- watchOS 9+ (declared in `Package.swift`; see known limitations)

## Package Integration

Add this package to your project and import `MotionLearning`:

```swift
import MotionLearning
import SwiftUI

struct ContentView: View {
    var body: some View {
        MotionLearning()
    }
}
```

## Architecture

- `Sources/MotionLearning/MotionLearning.swift`
  - Package entry view (tab navigation, environment wiring)
- `Sources/MotionLearning/UI/ViewModel/MotionViewModel.swift`
  - Main-actor view model that coordinates UI actions
- `Sources/MotionLearning/Data/Service`
  - `MotionService`: app-level orchestration
  - `MotionRecorder`: streaming motion capture and chunking
  - `MotionClassifier`: Core ML inference wrapper
- `Sources/MotionLearning/Data/Repository/MotionRepository.swift`
  - Core Data CRUD for `Motion`
- `Sources/MotionLearning/Domain/Model`
  - `Motion`, `MotionData`, `MotionSensorData`, `Prediction`, `Device`
- `Sources/MotionLearning/Domain/UseCase`
  - `SaveMotionDataCSVUseCase`, `TurnSoundOnUseCase`

## Data Flow

1. `MotionRecordingView` triggers `MotionViewModel.startRecording()`.
2. `MotionService` creates a `currentRecording` and starts `MotionRecorder`.
3. `MotionRecorder` accumulates `CMDeviceMotion` samples into 1-second chunks.
4. `MotionService.motionDataRecorded` maps samples to domain models and runs prediction.
5. New windows append to `currentRecording.data`.
6. Save writes session data to Core Data via `MotionRepository`.

## Label Semantics

`String.motionDescription` maps labels as:

- `-1` -> Not Skating
- `0` -> Skating
- `1` -> Single Push
- `2` -> Double Push

## Export

`SaveMotionDataCSVUseCase` exports one CSV per `MotionData` window into `NSTemporaryDirectory()`.

CSV columns:

- `AccelerationX`
- `AccelerationY`
- `AccelerationZ`
- `RotationX`
- `RotationY`
- `RotationZ`

## Permissions and Entitlements

This package uses APIs that require host-app configuration:

- Motion usage descriptions in `Info.plist` (Core Motion)
- Watch Connectivity capability when using watch sync
- Background behavior (iOS) if recording while app transitions to background

Configure these in the consuming app target.

## Localization

Localized strings are stored in:

- `Sources/MotionLearning/UI/Resources/Localizable.xcstrings`

## Development

Build from Xcode using the package workspace.

Current package resources:

- `UI/Resources`
- `Data/Repository/CoreML`

## Known Limitations

- `MotionClassifier` currently loads the model from `Bundle.main`; in Swift Package contexts this can fail because package resources live in `Bundle.module`.
- The package declares watchOS support, but some files currently use iOS-only APIs (`UIKit`/`UIApplication`/`UIViewControllerRepresentable`) without platform guards.
- There is no automated test target yet (unit/UI tests).

## Repository Layout

```text
motion-learning/
  Package.swift
  Sources/
    MotionLearning/
      MotionLearning.swift
      Data/
      Domain/
      UI/
```

## Suggested Next Steps

1. Replace `Bundle.main` with `Bundle.module` in model loading.
2. Add `#if os(iOS)` guards or platform-specific wrappers around iOS-only UI/utility code.
3. Add Swift Testing-based unit tests for model decoding/encoding, repository mapping, and CSV export.

# License

MIT
