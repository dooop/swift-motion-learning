# swift-motion-learning

`swift-motion-learning` is a Swift Package for generic motion capture and analysis. It provides:

- `MotionRecorder`: reusable Core Motion capture + watch connectivity primitives
- `MotionLearning`: iOS-oriented recording, prediction, history, relabeling, and export UI
- `MotionWorkout`: watch-oriented workout recording flow with optional sync to iPhone

## Requirements

- Xcode 16+
- Swift 6 (`// swift-tools-version: 6.0`)
- iOS 18+
- watchOS 11+

## Products

### `MotionLearning` (library)

High-level SwiftUI experience backed by Core Data and Core ML.

Current behavior:

- Records device motion at 50 Hz in 1-second windows
- Runs on-device prediction using configurable Core ML model resources per prediction mode
  (no built-in model mapping is hardcoded; provide your own)
- Stores sessions in Core Data (`MotionModel.xcdatamodel`)
- Shows recording history (date-range filtered)
- Supports session editing:
  - title editing
  - per-window label editing (configurable label options)
  - batch "all labels" editing
  - chart-based marker editing with relabel save-copy workflow
- Exports windows to CSV and shares via system share sheet (iOS)
- Optional watch sync commands/messages through `WatchConnectivityService`
- Optional sound feedback during recording

### `MotionRecorder` (library)

Reusable low-level components:

- `MotionRecorder` (`CMMotionManager`, 50 Hz, windowed callbacks)
- Domain models (`Motion`, `MotionData`, `MotionSensorData`, `Device`)
- `WatchConnectivityService` and connectivity command model
- iOS `BackgroundManager` helper

### `MotionWorkout` (library)

Watch-focused SwiftUI flow:

- Starts/stops `HKWorkoutSession` with configurable `activityType` and `locationType`
- Records motion windows via `MotionRecorder`
- Optional iPhone command sync (start/stop)
- Sends recorded windows back to iPhone through WatchConnectivity

## Quick Start

Add the package to your project, then import the product you need.

`MotionLearning`:

```swift
import MotionLearning
import SwiftUI

struct ContentView: View {
    var body: some View {
        MotionLearning(
            configuration: MotionLearningConfiguration(
                screenTitle: "Skate Detection",
                tabTitle: "Skate",
                tabSystemImage: "figure.skating",
                predictionModes: [
                    PredictionMode(id: "ride", title: "Ride"),
                    PredictionMode(id: "push", title: "Pushes")
                ],
                classifier: .init(
                    modelResourceNameByModeID: [
                        "ride": "RideClassifier",
                        "push": "PushClassifier"
                    ],
                    modelBundle: .main
                ),
                labelOptions: [
                    .init(value: 0, storedLabel: "0", displayName: "No push"),
                    .init(value: 1, storedLabel: "1", displayName: "Single push"),
                    .init(value: 2, storedLabel: "2", displayName: "Double push")
                ],
                marker: .init(
                    sectionTitle: "Detected pushes",
                    emptyStateText: "No pushes marked yet.",
                    markerTitle: "Push",
                    markerListItemTitle: "Push",
                    markerAccessibilityTitle: "Push marker"
                )
            )
        )
    }
}
```

`MotionWorkout`:

```swift
import MotionWorkout
import SwiftUI
import HealthKit

struct WatchContentView: View {
    var body: some View {
        MotionWorkout(
            configuration: MotionWorkoutConfiguration(
                activityType: .other,
                locationType: .outdoor
            )
        )
    }
}
```

`MotionRecorder`:

```swift
import MotionRecorder
```

## Host App Configuration

Configure these in the consuming app target:

- Motion usage description (`Info.plist`)
- Watch Connectivity capability (if syncing watch/phone)
- HealthKit workout capability and entitlements (for `MotionWorkout`)
- Background behavior support as needed for long recordings (iOS)

## Resources

Package target resources currently include:

- `Sources/MotionLearning/UI/Resources`
- `Sources/MotionLearning/Data/Repository/CoreML`

## Repository Layout

```text
motion-learning/
  Package.swift
  Sources/
    MotionLearning/
    MotionRecorder/
    MotionWorkout/
```

## License

MIT
