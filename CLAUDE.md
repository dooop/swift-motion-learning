# CLAUDE.md

Project guide for Claude Code working in `swift-motion-learning`.

> **Canonical reference:** [`AGENTS.md`](./AGENTS.md) holds the full module map, key-files-by-concern, architecture rules, and migration notes. Read it first. This file adds Claude Code–specific workflow and the non-negotiable invariants.

## What this is

A Swift Package (three library targets) for embedding motion **recording → labeling → CoreML classification → charting → persistence → CSV export → watch sync** into host iOS/watchOS apps. See [`README.md`](./README.md) for the feature set and `AGENTS.md` for internals.

- `Motion` — shared sensor models + recorder/connectivity actors (no deps).
- `MotionLearning` — iOS layer (SwiftData, CoreML, SwiftUI).
- `MotionLearningWorkout` — watchOS/iOS HealthKit workout layer.

## Invariants — do not violate

1. **Observation, not Combine.** The migration is complete. Never reintroduce `ObservableObject`, `@Published`, `.assign(to:)`, `@StateObject`, `@ObservedObject`, `@EnvironmentObject`, `NavigationView`, or `@Environment(\.presentationMode)`.
2. **Actors produce data; `@MainActor @Observable` view models translate it.** Expose service state via computed properties that delegate to the `@Observable` source (e.g. `var recording: Bool { motionService.recording }`) — don't bridge/copy state.
3. **`Motion` stays UI- and SwiftData-free.** New ML features → `MotionLearning`. New HealthKit features → `MotionLearningWorkout`.
4. **`MotionRepository` uses a per-call `ModelContext`** — intentional for actor isolation; do not switch to a shared context.
5. **Platform-specific code** goes behind `#if os(iOS)` / `#if os(watchOS)` / `#if canImport(...)`.
6. **No force unwrap/try** in async or persistence paths; decode external payloads defensively.
7. `BackgroundManagementService` is the **only** sanctioned singleton.

## Working with Xcode (this environment)

Prefer the `xcode-tools` MCP server over shell commands:

- **Build:** `BuildProject` (authoritative, slower).
- **Fast diagnostics:** `XcodeRefreshCodeIssuesInFile` after edits to a Swift file (catches unresolved types / hallucinated APIs in ~seconds).
- **Try code:** `RunCodeSnippet` for lightweight experiments.
- **New/unknown APIs:** use `DocumentationSearch` — especially for FoundationModels, CoreAI, Liquid Glass, and recent SwiftUI. Don't assume; verify.

Run `swift build` and `swift test` (or `BuildProject`) after refactors to catch cross-platform breaks. Tests live in `Tests/MotionLearningTests` (Swift Testing).

## Code style

- 4-space indentation; PascalCase types, camelCase members; `@State private var` for view state, `let` for constants.
- Keep changes scoped to the request; don't refactor unrelated code.
- Match surrounding idiom and comment density.

## Where the real work is (see AGENTS.md "Known Follow-up Work")

Optional FoundationModels summaries · watch-side `markEvent()` gesture · CoreAI only when a custom model architecture exists. The 2026-07 production pass covered logging, tests + CI, label provenance (`MotionLabelSource`), incremental recording persistence, session CSV export, and the marker "Apply labels" flow.
