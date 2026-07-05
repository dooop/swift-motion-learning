# swift-motion-learning

`swift-motion-learning` is a Swift Package providing embeddable iOS/watchOS UI and infrastructure for **recording, labeling, classifying, charting, exporting, and syncing** 6-axis motion sensor data (CoreMotion accelerometer + gyroscope).

It is a reusable library, not a standalone app — drop a single `View` into a host app and configure it for your activity.

## Products

| Product | Platform focus | Purpose |
|---|---|---|
| `Motion` | shared / platform-agnostic | Sensor domain models + async infrastructure (recorder actor, watch-connectivity actor) |
| `MotionLearning` | iOS | Recording, CoreML prediction, history, per-window relabeling, interactive chart + markers, CSV export |
| `MotionLearningWorkout` | watchOS (+ iOS) | HealthKit workout session + motion recording with optional iPhone sync |

`Motion` has no dependencies. `MotionLearning` and `MotionLearningWorkout` both depend on `Motion`.

## Platform Support

- iOS 18+
- watchOS 11+
- macOS 15+ (builds with stubs; runtime features target iOS/watchOS)
- Swift 6 / swift-tools-version 6.0

## Features

- **Real-time recording** — `MotionRecordingService` (actor) streams windowed `MotionChunk`s over `AsyncStream`; window timestamps mark the window *start* (boot-time-calibrated wall clock).
- **Crash-safe capture** — windows are persisted incrementally as they arrive; storage failures (including the in-memory fallback) surface as a UI banner instead of silently losing data.
- **On-device classification** — `MotionClassifier` (actor) runs each window through CoreML models, selectable per "prediction mode", with a configurable probability threshold. The model's feature interface is validated on load; the recurrent state shape is read from the model description.
- **Label provenance** — every label carries a `MotionLabelSource` (`.human` or `.predicted(model:probability:)`), so model output never masquerades as ground truth in training exports.
- **Live event marking** — a "Mark Event" button (with haptic) drops markers while recording; markers persist with the session and seed the chart.
- **History & relabeling** — session summaries (label distribution, needs-review badge, filter) load without touching samples; labels are edited via menus and written in place.
- **Review flow** — `MotionReviewView` orders windows by need (unlabeled first, then least-confident predictions) with one-tap accept/label chips.
- **Interactive chart** — `MotionSessionChartView` plots acceleration with Swift Charts and supports draggable/zoomable/pannable **markers**; "Apply labels from markers" re-derives window labels in place.
- **CSV export** — one CSV per session (`window_index, label, label_source, label_probability, …`) ready for Create ML; export a single session or every session in a date range.
- **Watch ↔ phone sync** — `WatchConnectivityService` (actor) relays typed `ConnectivityCommand`s over `AsyncStream`; falls back to queued `transferUserInfo` delivery when the counterpart is unreachable.
- **Workout flow** — the watch target wraps an `HKWorkoutSession` around motion capture and can forward recorded windows to the paired iPhone.
- **Provenance metadata** — sessions store sampling config, device, app version, and live-prediction model name (`RecordingProvenance`).

## Architecture

State is modeled with the **Observation** framework (`@Observable`), not Combine. Async producers are **actors** that emit `AsyncStream`s; `@MainActor @Observable` view models translate that data into UI state. Views read view-model properties directly and are re-rendered at property granularity.

```
CoreMotion ─▶ MotionRecordingService (actor, AsyncStream<MotionChunk>)
                      │
                      ▼
            MotionService (@MainActor @Observable)
              ├─▶ MotionClassifier (actor, CoreML)
              ├─▶ MotionRepository (actor, SwiftData)
              ├─▶ WatchConnectivityService (actor)
              └─▶ AudioPlayer
                      │
                      ▼
            MotionViewModel (@MainActor @Observable) ─▶ SwiftUI views
```

### `Motion`

- `MotionRecordingService` — actor; CoreMotion device-motion capture, buffers samples into fixed-size windows.
- `WatchConnectivityService` — actor; wraps `WCSession` behind `AsyncStream<ConnectivityCommand>`.
- `BackgroundManagementService` — iOS-only `@MainActor` helper (disables idle timer, manages background task). The one intentional singleton.
- Domain models: `Motion`, `MotionData`, `MotionSensorData`, `Device`, `MotionChunk`, `ConnectivityCommand` — `Codable + Sendable`.

### `MotionLearning`

- `MotionService` — `@MainActor @Observable`; owns the recorder, classifier, repository, connectivity, and audio; orchestrates recording, prediction, persistence, and incoming watch commands.
- `MotionViewModel` — `@MainActor @Observable`; UI facade. Recording state is exposed as computed properties that delegate to `MotionService`, so Observation tracks the source directly (no manual bridging).
- `MotionRepository` — actor; throwing SwiftData CRUD with a per-call `ModelContext`, incremental `appendWindow`, in-place label updates, and sample-free `fetchSummaries`.
- `MotionClassifier` — actor (behind the `MotionClassifying` protocol); CoreML inference with interface validation and a model cache keyed by resource name.
- Views: `MotionRecordingView`, `MotionHistoryView`, `MotionDetailView`, `MotionReviewView`, `MotionSessionChartView`, `MotionDataView`, `ShareView`.

### `MotionLearningWorkout`

- `Workout` — `@MainActor @Observable`; HealthKit session + motion recording (iOS/watchOS), with a stub for other platforms.
- `WorkoutViewModel` — `@MainActor @Observable`; workout lifecycle + optional phone sync.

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
                storage: .init(inMemoryOnly: false),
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

The classifier expects CoreML models with named feature inputs `AccelerationX/Y/Z`, `RotationX/Y/Z`, and `stateIn`, producing `label` (String) and `labelProbability` (dictionary) outputs — the shape produced by a Create ML recurrent activity/gesture classifier.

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

- Motion usage description (`NSMotionUsageDescription`)
- Watch Connectivity capability (if watch/phone sync is enabled)
- HealthKit entitlement/capabilities (for `MotionLearningWorkout`)
- Background mode expectations for long iOS capture sessions
- Bundled `.mlmodelc` classifier resources matching `modelResourceNameByModeID`

All three targets ship a `PrivacyInfo.xcprivacy`; the `Motion` manifest declares the system-boot-time API (reason `35F9.1`, timestamp calibration).

## Repository Layout

```text
swift-motion-learning/
  Package.swift
  README.md
  AGENTS.md        # contributor / agent guide
  CLAUDE.md        # Claude Code project guide
  Sources/
    Motion/
    MotionLearning/
    MotionLearningWorkout/
```

## Build

```bash
swift build
swift test
```

CI (`.github/workflows/ci.yml`) runs both on every push/PR.

> Persistence uses SwiftData with no legacy migration path. Schema changes are a clean reset.

## License

MIT
