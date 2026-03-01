# AGENTS.md

## Current Direction

This repository is being modernized around:

- strict iOS/watchOS separation
- actor-based async workflows (`async/await`, `AsyncStream`)
- SwiftData persistence (Core Data removed from active target wiring)
- dependency-injected services (no global `shared` app services)

## Module Names

- `Motion` (target path: `Sources/MotionRecorder`)
- `MotionLearning` (target path: `Sources/MotionLearning`)
- `MotionLearningWorkout` (target path: `Sources/MotionWorkout`)

Do not reintroduce the old public module names (`MotionRecorder`, `MotionWorkout`).

## Architecture Rules

- Keep `Motion` free of app UI concerns.
- Keep UI state in `@MainActor` view models.
- Keep async producers in actors (`MotionRecorder`, `WatchConnectivityService`).
- Avoid singleton state for app orchestration.
- New business behavior should be added as use cases or service methods, not directly in views.

## Persistence Rules

- SwiftData is the persistence backend for `MotionLearning`.
- No legacy migration support is required right now (clean reset accepted).
- If schema changes are introduced, document data reset implications in `README.md`.

## Platform Separation Rules

- iOS/watch-only APIs must be behind `#if os(iOS) || os(watchOS)` (or stricter).
- Keep macOS stubs compiling where needed for local package builds.
- Avoid adding iOS-only imports (`UIKit`, `HealthKit`, etc.) in cross-platform files without guards.

## Async and Concurrency Rules

- Prefer `AsyncStream` for continuous event delivery.
- Prefer actor isolation over manual locking.
- Avoid force unwrap/force try in async or persistence paths.
- Handle external payload decoding defensively (`try?` + graceful ignore/log).

## Testing and Verification

- Run `swift build` after refactors.
- Add tests when introducing non-trivial business logic changes (targets currently have no tests).

## Known Follow-up Work

- Expand use-case layer coverage (fetch/save/delete/predict/sync flows are still service-centric).
- Add explicit protocol abstractions for repositories/connectivity/recorder to improve testability.
- Add retry/backoff and deduplication strategy for watch-to-phone sync if delivery guarantees are needed later.
- Replace remaining `print` diagnostics with a structured logging approach.
