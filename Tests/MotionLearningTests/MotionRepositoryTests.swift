//
//  MotionRepositoryTests.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation
import Motion
import Testing

@testable import MotionLearning

@Suite("MotionRepository (in-memory)")
struct MotionRepositoryTests {

  private func makeRepository() -> MotionRepository {
    MotionRepository(storage: .init(inMemoryOnly: true))
  }

  private func makeWindow(
    at seconds: TimeInterval, label: String? = nil, source: MotionLabelSource? = nil
  ) -> MotionData {
    MotionData(
      label: label,
      labelSource: source,
      device: "phone",
      timestamp: Date(timeIntervalSince1970: seconds),
      data: [
        MotionSensorData(
          id: UUID(), timestamp: seconds, accelerationX: 1, accelerationY: 2, accelerationZ: 3,
          rotationX: 4, rotationY: 5, rotationZ: 6)
      ])
  }

  private func makeMotion(windows: [MotionData] = []) -> Motion {
    Motion(
      id: UUID(),
      timestamp: Date(timeIntervalSince1970: 100),
      title: "Session",
      data: windows,
      markers: [Date(timeIntervalSince1970: 101)],
      provenance: RecordingProvenance(
        sampleInterval: 0.02, windowDuration: 1.0, device: "phone",
        appVersion: "1.0", modelName: "RideClassifier"))
  }

  @Test("save and fetch round-trips a full session")
  func saveFetchRoundTrip() async throws {
    let repository = makeRepository()
    let motion = makeMotion(windows: [
      makeWindow(at: 100, label: "1", source: .human),
      makeWindow(at: 101, label: "0", source: .predicted(model: "M", probability: 0.8)),
    ])

    try await repository.saveMotion(motion)
    let fetched = try await repository.fetchMotion(id: motion.id)

    let unwrapped = try #require(fetched)
    #expect(unwrapped.title == "Session")
    #expect(unwrapped.markers == motion.markers)
    #expect(unwrapped.provenance?.modelName == "RideClassifier")
    #expect(unwrapped.data.map(\.label) == ["1", "0"])
    #expect(unwrapped.data[0].labelSource == .human)
    #expect(unwrapped.data[1].labelSource == .predicted(model: "M", probability: 0.8))
    #expect(unwrapped.data[0].data.count == 1)
  }

  @Test("appendWindow creates the session then appends incrementally")
  func appendWindow() async throws {
    let repository = makeRepository()
    let motion = makeMotion()

    try await repository.appendWindow(makeWindow(at: 100), to: motion)
    try await repository.appendWindow(makeWindow(at: 101), to: motion)

    let fetched = try #require(try await repository.fetchMotion(id: motion.id))
    #expect(fetched.data.count == 2)
    #expect(fetched.provenance?.sampleInterval == 0.02)
  }

  @Test("updateWindowLabels changes labels in place")
  func updateLabels() async throws {
    let repository = makeRepository()
    let window = makeWindow(at: 100, label: "0", source: .predicted(model: "M", probability: 0.6))
    let motion = makeMotion(windows: [window])
    try await repository.saveMotion(motion)

    try await repository.updateWindowLabels(
      sessionID: motion.id,
      updates: [WindowLabelUpdate(windowID: window.id, label: "2", source: .human)])

    let fetched = try #require(try await repository.fetchMotion(id: motion.id))
    #expect(fetched.data.first?.label == "2")
    #expect(fetched.data.first?.labelSource == .human)
  }

  @Test("summaries count labels without loading samples")
  func summaries() async throws {
    let repository = makeRepository()
    let motion = makeMotion(windows: [
      makeWindow(at: 100, label: "1", source: .human),
      makeWindow(at: 101, label: "1", source: .predicted(model: "M", probability: 0.7)),
      makeWindow(at: 102),
    ])
    try await repository.saveMotion(motion)

    let summaries = try await repository.fetchSummaries(
      from: Date(timeIntervalSince1970: 0), to: Date(timeIntervalSince1970: 200))

    let summary = try #require(summaries.first)
    #expect(summary.windowCount == 3)
    #expect(summary.labelCounts == ["1": 2])
    #expect(summary.unlabeledCount == 1)
    #expect(summary.unverifiedCount == 1)
    #expect(summary.needsReview)
  }

  @Test("delete removes the session")
  func delete() async throws {
    let repository = makeRepository()
    let motion = makeMotion(windows: [makeWindow(at: 100)])
    try await repository.saveMotion(motion)

    try await repository.deleteMotion(id: motion.id)

    #expect(try await repository.fetchMotion(id: motion.id) == nil)
  }

  @Test("updateSession persists title and markers")
  func updateSession() async throws {
    let repository = makeRepository()
    let motion = makeMotion(windows: [makeWindow(at: 100)])
    try await repository.saveMotion(motion)

    let markers = [Date(timeIntervalSince1970: 105)]
    try await repository.updateSession(id: motion.id, title: "Renamed", markers: markers)

    let fetched = try #require(try await repository.fetchMotion(id: motion.id))
    #expect(fetched.title == "Renamed")
    #expect(fetched.markers == markers)
  }
}
