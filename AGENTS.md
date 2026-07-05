# AGENTS.md

## What This Project Does

A Swift Package that provides reusable iOS/watchOS components for recording, labeling, charting, and classifying motion sensor data (accelerometer + gyroscope via CoreMotion). Intended to be embedded in host apps as a library. Supports real-time classification via CoreML models, an interactive Swift Charts session view with draggable markers, watch-to-phone sync via WatchConnectivity, SwiftData persistence, and CSV export.

---

## Module Map

| Target | Sources path | Purpose |
|---|---|---|
| `Motion` | `Sources/Motion/` | Platform-agnostic motion primitives: sensor models, recorder actor, WatchConnectivity actor |
| `MotionLearning` | `Sources/MotionLearning/` | iOS app layer: SwiftData persistence, CoreML classification, SwiftUI views, view models |
| `MotionLearningWorkout` | `Sources/MotionLearningWorkout/` | watchOS/iOS workout layer: HealthKit session + motion recording + phone sync |

`Motion` has no dependencies. `MotionLearning` and `MotionLearningWorkout` both depend on `Motion`.

---

## State & Concurrency Model (current)

This project uses the **Observation** framework, not Combine. The Combine → `@Observable` migration is **complete** — do not reintroduce `ObservableObject`, `@Published`, `.assign(to:)`, `@StateObject`, `@ObservedObject`, `@EnvironmentObject`, `NavigationView`, or `@Environment(\.presentationMode)`.

- View models and main-thread services are `@MainActor @Observable` classes.
- View models expose service state via **computed properties that delegate to the underlying `@Observable` service** (e.g. `var recording: Bool { motionService.recording }`) so Observation tracks the source property — there is no manual state bridging.
- Async producers are **actors** that emit `AsyncStream`s.
- Views read view-model properties directly; use `@Environment(MotionViewModel.self)` for injection and `@Bindable` for two-way bindings.

---

## Key Files by Concern

### Motion recording pipeline
- `Motion/Data/Service/MotionRecordingService.swift` — actor; streams windowed `MotionChunk` via `AsyncStream`. Multiple subscribers via a `[UUID: Continuation]` map. Buffers samples into windows of `windowDuration / sampleInterval`.
- `Motion/Data/Service/WatchConnectivityService.swift` — actor; wraps `WCSession` behind `AsyncStream<ConnectivityCommand>` using a `WCSessionDelegate` proxy.
- `Motion/Data/Service/BackgroundManagementService.swift` — iOS-only, `@MainActor`; disables idle timer and manages the background task lifecycle. **The one intentional singleton — do not replicate.**

### Domain models (`Motion`)
- `Motion/Domain/Model/MotionSensorData.swift` — 6-axis sample (accel XYZ + rotation XYZ), `Codable + Sendable`.
- `Motion/Domain/Model/Motion.swift` — top-level session container, `Codable + Sendable`.
- `Motion/Domain/Model/MotionData.swift` — one labeled window of samples from one device; `encode()/decode()` use PropertyList; `formatTimestamps()` rebases timestamps to window start.
- `Motion/Domain/Model/MotionChunk.swift`, `ConnectivityCommand.swift`, `Device.swift`.

### SwiftData persistence (`MotionLearning`)
- `Data/Repository/MotionRepository.swift` — actor; owns `ModelContainer`; throwing CRUD plus `fetchSummaries` (metadata only, no samples), `appendWindow` (incremental persistence during recording), `updateWindowLabels`/`updateSession` (in-place, no sample rewrite), and a smart-upsert `saveMotion`. Creates a per-call `ModelContext` (intentional for actor isolation — do not change to a shared context). Falls back to in-memory store on container failure and exposes it via `storageState` (surfaced as a UI banner).
- `Data/Model/MotionSessionRecord.swift` — `@Model` root, cascade-deletes windows.
- `Data/Model/MotionWindowRecord.swift` — `@Model` window, cascade-deletes samples.
- `Data/Model/MotionSampleRecord.swift` — `@Model` leaf sample.

### ML classification (CoreML)
- `Data/Service/MotionClassifier.swift` — actor behind the `MotionClassifying` protocol (test injection); loads `.mlmodelc` models, validates the feature interface against `modelDescription` on load, and derives the `stateIn` shape from the model (no hardcoded `[400]`). Expects feature keys `AccelerationX/Y/Z`, `RotationX/Y/Z`, `stateIn`; reads `label` + `labelProbability` outputs; failures are logged via `os.Logger`. See **CoreML → CoreAI** below.

### App orchestration (`MotionLearning`)
- `Data/Service/MotionService.swift` — `@MainActor @Observable`; owns recorder, player, repository, classifier, connectivity; drives recording stream, prediction, persistence, and incoming connectivity commands.
- `UI/ViewModel/MotionViewModel.swift` — `@MainActor @Observable`; UI facade over `MotionService`.

### UI (`MotionLearning`)
- `UI/View/MotionRecordingView.swift` — record button, live "Mark Event" button (haptic), elapsed time + window/marker counters, storage warning banner, error alert, sound/sync toggles, history sheet.
- `UI/View/MotionHistoryView.swift` — date-range pickers, session summaries with label distribution + needs-review badge, "needs review" filter, range CSV export, lazy full-session loader.
- `UI/View/MotionDetailView.swift` — session detail: label menus with provenance badges (human ✓ / predicted %), predict with progress/cancel, share, chart link, review entry.
- `UI/View/MotionReviewView.swift` — active-learning review: unlabeled + least-confident windows first, one-tap accept/label chips.
- `UI/View/MotionSessionChartView.swift` — Swift Charts plot with draggable/zoomable/pannable markers; "Apply labels from markers" relabels windows in place (via `MarkerLabeling`). **Largest, most complex view.**
- `UI/View/MotionDataView.swift`, `ShareView.swift`.

### Public entry points
- `MotionLearning/MotionLearning.swift` — `public struct MotionLearning: View`.
- `MotionLearningWorkout/MotionLearningWorkout.swift` — `public struct MotionLearningWorkout: View`.

### Configuration
- `MotionLearning/Domain/Model/MotionLearningConfiguration.swift` — nested config (`recording`, `storage`, `prediction`, `ui`, `marker`, `labelOptions`) plus computed helpers for label/marker mapping. Passed from the host app.

---

## Architecture Rules

- Keep `Motion` free of app UI concerns and SwiftData.
- Keep UI state in `@MainActor` view models; actors produce data, view models translate it.
- Expose service state through computed properties that delegate to `@Observable` sources — don't copy/bridge state.
- Keep async producers in actors; prefer `AsyncStream` for continuous events; prefer actor isolation over manual locking.
- Avoid singletons for app orchestration (`BackgroundManagementService` is the sole exception).
- New business behavior belongs in use cases or service methods, not in views.
- Platform-specific APIs behind `#if os(iOS)`, `#if os(watchOS)`, or `#if canImport(...)`.
- Avoid force unwrap/force try in async or persistence paths; decode external payloads defensively (`try?` + graceful ignore).

---

## CoreML → CoreAI Migration

### Current (CoreML)

`MotionClassifier.swift` uses `import CoreML`, `.mlmodelc` models, `MLMultiArray`, `MLDictionaryFeatureProvider` with named keys, synchronous `model.prediction(from:)` on the actor, and synchronous `MLModel(contentsOf:)` loading.

### Future (CoreAI, iOS 27+)

CoreAI (`import CoreAI`) targets custom neural-network architectures authored in PyTorch and compiled to `.aimodel`. It is **not** a drop-in replacement for Create ML output.

```swift
import CoreAI

let model = try await AIModel(contentsOf: aimodelURL)
let function = try await model.loadFunction(named: "classify")

let accX = NDArray(shape: [50], scalars: sensorData.map(\.accelerationX))
// ... one NDArray per input channel

var outputBuffer = NDArray(shape: [numClasses], scalarType: .float32)
try await function.run(inputs: [accX, accY, accZ, rotX, rotY, rotZ],
                       states: nil, outputViews: [&outputBuffer])
```

Differences: `AIModel`/`InferenceFunction` (async load, `Sendable`) vs `MLModel`; `NDArray` (typed, no `NSNumber` boxing) vs `MLMultiArray`; positional inputs vs named dictionary; `.aimodel` compiled with `xcrun coreai-build compile`.

| Scenario | Use |
|---|---|
| Create ML gesture/activity classifier | CoreML (`.mlmodelc`) — **keep as-is** |
| Custom LSTM/transformer for motion sequences | CoreAI (`.aimodel`, iOS 27+) |
| On-device LLM (text in / text out) | FoundationModels (`LanguageModelSession`) |

Keep the current `MotionClassifier` on CoreML until a custom architecture is authored. The actor boundary stays the same — only internal inference code changes.

---

## FoundationModels (Apple Intelligence, iOS 18.1+)

`FoundationModels` provides Apple's on-device LLM (text in / text out). Not for raw sensor classification, but useful at the app layer. Requires Apple Intelligence to be enabled.

```swift
import FoundationModels

guard SystemLanguageModel.default.isAvailable else { return }
let session = LanguageModelSession()

@Generable
struct SessionSummary { var headline: String; var keyObservations: [String] }

let summary = try await session.respond(
    to: "Summarize this motion session: \(description)",
    generating: SessionSummary.self)
```

Candidate features: session title suggestions, label descriptions, post-workout summaries, CSV annotations. Add a `MotionSummaryService` (actor or `@Observable`) gated behind an availability check; degrade gracefully when unavailable.

---

## Platform Targets

Current: `iOS 18`, `watchOS 11`, `macOS 15`.

| Feature | Minimum platform |
|---|---|
| SwiftData / `@Observable` | iOS 17 / watchOS 10 |
| FoundationModels | iOS 18.1 (Apple Intelligence devices) |
| CoreAI + `.aimodel` | iOS 27 / macOS 27 |
| SwiftUI reorderable drag | iOS 27 / macOS 27 |

When targeting iOS 27, bump `Package.swift` and consider gating FoundationModels features behind availability.

---

## Persistence Rules

- SwiftData is the only persistence backend for `MotionLearning`. No Core Data.
- No legacy migration support required (clean reset accepted).
- `MotionRepository` creates a new `ModelContext` per call — intentional; do not change to a shared context.
- Document data-reset implications in `README.md` if the schema changes.

---

## Testing and Verification

- Run `swift build` and `swift test` after refactors — CI (`.github/workflows/ci.yml`) enforces both on macOS.
- `Tests/MotionLearningTests` (Swift Testing) covers: label-option mapping, `MarkerLabeling`, session CSV export, `Motion`/`MotionData` codable backward compatibility, `ConnectivityCommand` round-trips, and `MotionRepository` CRUD/summaries against an in-memory store.
- `MotionClassifier` is injectable via the `MotionClassifying` protocol (`MotionService.init(configuration:classifier:)`).

---

## Known Follow-up Work (current — verify before relying on)

Done in the production-readiness pass (2026-07): error propagation + `os.Logger` everywhere, Swift Testing target + CI, `SensorRecorder` deleted, session-level CSV export (`ExportMotionCSVUseCase`), marker "Apply labels" flow (replaced the hidden "Save copy" button; logic extracted to `MarkerLabeling`), classifier interface validation + dynamic `stateIn` shape, watchOS haptic in `AudioPlayer`, label provenance (`MotionLabelSource`), incremental recording persistence, live event markers, review view, history summaries, privacy manifests.

What actually remains:

- **FoundationModels integration** — add `MotionSummaryService` for session/label summarization (see above).
- **CoreAI migration** — only when a custom model architecture is needed (iOS 27+, see above).
- **Watch-side event marking** — `markEvent()` exists on iOS; a crown/tap gesture on watchOS could feed the same markers.
- **Protocol for `MotionRepository`/`WatchConnectivityService`** — `MotionClassifying` exists; extract the other two only when a test actually needs a fake.
