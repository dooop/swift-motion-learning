# swift-motion-learning

`swift-motion-learning` is a Swift Package for motion capture, analysis, and watch workout syncing.

## Products

- `Motion`: shared motion domain models + async infrastructure
- `MotionLearning`: iOS recording, prediction, history, relabeling, and export UI
- `MotionLearningWorkout`: watch-focused workout flow with optional iPhone sync

## Platform Support

- iOS 18+
- watchOS 11+
- macOS 15+ (build support/stubs only; runtime features are focused on iOS/watchOS)

## What Changed

- Target rename:
  - `MotionRecorder` -> `Motion`
  - `MotionWorkout` -> `MotionLearningWorkout`
- Persistence moved from Core Data to SwiftData (clean reset; no migration path included).
- Shared singletons removed from app flows.
- Async architecture modernized:
  - `MotionRecorder` is actor-based and emits `AsyncStream<MotionChunk>`
  - `WatchConnectivityService` is actor-based and emits `AsyncStream<ConnectivityCommand>`
- MotionLearning configuration was redesigned into nested domains (`recording`, `storage`, `prediction`, `ui`, `marker`, `labelOptions`).

## Architecture

### `Motion`

- `MotionRecorder` actor for motion capture
- `WatchConnectivityService` actor for watch/phone messaging
- Shared domain models: `Motion`, `MotionData`, `MotionSensorData`, `Device`
- Typed connectivity command model: `ConnectivityCommand`

### `MotionLearning`

- iOS-focused SwiftUI flow
- SwiftData-backed repository (`MotionRepository`)
- `MotionService` orchestrates recorder, classifier, connectivity, and persistence
- `MotionViewModel` remains UI-facing and `@MainActor`

### `MotionLearningWorkout`

- Watch-focused SwiftUI workflow
- `WorkoutViewModel` orchestrates workout lifecycle and optional sync
- `Workout` captures motion chunks from `MotionRecorder` and stores session data in memory for sync

## Configuration

### MotionLearning

```swift
import MotionLearning
import SwiftUI

struct ContentView: View {
    var body: some View {
        MotionLearning(
            configuration: MotionLearningConfiguration(
                recording: .init(
                    sampleInterval: 0.02,
                    windowDuration: 1.0,
                    soundOnByDefault: true,
                    syncWatchByDefault: false
                ),
                storage: .init(
                    inMemoryOnly: false
                ),
                prediction: .init(
                    modes: [
                        PredictionMode(id: "ride", title: "Ride"),
                        PredictionMode(id: "push", title: "Push")
                    ],
                    defaultModeID: "ride",
                    classifier: .init(
                        probabilityThreshold: 0.7,
                        modelResourceNameByModeID: [
                            "ride": "RideClassifier",
                            "push": "PushClassifier"
                        ],
                        modelBundle: .main
                    )
                ),
                ui: .init(
                    screenTitle: "Skate Detection",
                    tabTitle: "Skate",
                    tabSystemImage: "figure.skating",
                    historyTitle: "History"
                ),
                labelOptions: [
                    .init(value: 0, storedLabel: "0", displayName: "No push"),
                    .init(value: 1, storedLabel: "1", displayName: "Single push"),
                    .init(value: 2, storedLabel: "2", displayName: "Double push")
                ],
                marker: .init(
                    sectionTitle: "Detected pushes",
                    markerTitle: "Push"
                )
            )
        )
    }
}
```

### MotionLearningWorkout

```swift
import MotionLearningWorkout
import SwiftUI
import HealthKit

struct WatchContentView: View {
    var body: some View {
        MotionLearningWorkout(
            configuration: MotionLearningWorkoutConfiguration(
                activityType: .other,
                locationType: .outdoor,
                recorder: .init(sampleInterval: 0.02, windowDuration: 1.0),
                syncPhoneByDefault: true
            )
        )
    }
}
```

## Host App Requirements

Configure these in the consuming app targets:

- Motion usage description (`Info.plist`)
- Watch Connectivity capability (if watch/phone sync is enabled)
- HealthKit entitlement/capabilities (for `MotionLearningWorkout`)
- Any background behavior expectations for long iOS capture sessions

## Repository Layout

```text
swift-motion-learning/
  Package.swift
  Sources/
    Motion/
    MotionLearning/
    MotionLearningWorkout/
```

## Build

```bash
swift build
```

## License

MIT
