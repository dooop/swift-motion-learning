# swift-motion-learning

`swift-motion-learning` is a Swift Package for skating motion capture and analysis. It provides:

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
- Runs on-device prediction using `SkateClassifier.mlmodel`
- Stores sessions in Core Data (`MotionModel.xcdatamodel`)
- Shows recording history (date-range filtered)
- Supports session editing:
  - title editing
  - per-window label editing (`-1...2`)
  - batch "all labels" editing
  - chart-based push marker editing with relabel save-copy workflow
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

- Starts/stops `HKWorkoutSession` (`.skatingSports`, outdoor)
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
        MotionLearning()
    }
}
```

`MotionWorkout`:

```swift
import MotionWorkout
import SwiftUI

struct WatchContentView: View {
    var body: some View {
        MotionWorkout()
    }
}
```

`MotionRecorder`:

```swift
import MotionRecorder
```

## Data and Labels

Each `MotionData` window contains:

- `AccelerationX`, `AccelerationY`, `AccelerationZ`
- `RotationX`, `RotationY`, `RotationZ`

Label mapping (`String.motionDescription`):

- `-1` = Not Skating
- `0` = Skating
- `1` = Single Push
- `2` = Double Push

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

## Known Limitations

- `MotionClassifier` loads `SkateClassifier` from `Bundle.main`; package resources are usually in `Bundle.module`.
- The package declares watchOS support globally, but `MotionLearning` includes iOS-only APIs (`UIApplication`, `UIViewControllerRepresentable`) and is not fully platform-guarded.
- No automated test target is currently included.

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
