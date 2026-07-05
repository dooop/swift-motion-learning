//
//  MotionCodableTests.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation
import Testing

@testable import Motion

@Suite("Motion domain model coding")
struct MotionCodableTests {

  @Test("MotionData round-trips with label source and id")
  func motionDataRoundTrip() throws {
    let original = MotionData(
      label: "1",
      labelSource: .predicted(model: "RideClassifier", probability: 0.83),
      device: "phone",
      timestamp: Date(timeIntervalSince1970: 1_000),
      data: [
        MotionSensorData(
          id: UUID(), timestamp: 0.02, accelerationX: 1, accelerationY: 2, accelerationZ: 3,
          rotationX: 4, rotationY: 5, rotationZ: 6)
      ])

    let decoded = try MotionData.decode(try original.encode())
    #expect(decoded.id == original.id)
    #expect(decoded.label == "1")
    #expect(decoded.labelSource == original.labelSource)
    #expect(decoded.data.count == 1)
  }

  @Test("Legacy MotionData payloads without id/labelSource still decode")
  func legacyMotionDataDecodes() throws {
    let legacy: [String: Any] = [
      "label": "2",
      "device": "watch",
      "timestamp": Date(timeIntervalSince1970: 500),
      "data": [[String: Any]](),
    ]
    let payload = try PropertyListSerialization.data(
      fromPropertyList: legacy, format: .binary, options: 0)

    let decoded = try MotionData.decode(payload)
    #expect(decoded.label == "2")
    #expect(decoded.device == "watch")
    #expect(decoded.labelSource == nil)
  }

  @Test("Legacy Motion payloads without markers/provenance still decode")
  func legacyMotionDecodes() throws {
    let legacy: [String: Any] = [
      "id": UUID().uuidString,
      "timestamp": Date(timeIntervalSince1970: 500),
      "data": [[String: Any]](),
    ]
    let payload = try PropertyListSerialization.data(
      fromPropertyList: legacy, format: .binary, options: 0)

    let decoded = try Motion.decode(payload)
    #expect(decoded.markers.isEmpty)
    #expect(decoded.provenance == nil)
  }

  @Test("Motion round-trips markers and provenance")
  func motionRoundTrip() throws {
    let markers = [Date(timeIntervalSince1970: 10), Date(timeIntervalSince1970: 20)]
    let original = Motion(
      id: UUID(),
      timestamp: Date(timeIntervalSince1970: 0),
      title: "Session",
      data: [],
      markers: markers,
      provenance: RecordingProvenance(
        sampleInterval: 0.02, windowDuration: 1.0, device: "phone",
        appVersion: "1.2.3", modelName: "RideClassifier"))

    let decoded = try Motion.decode(try original.encode())
    #expect(decoded.markers == markers)
    #expect(decoded.provenance?.sampleInterval == 0.02)
    #expect(decoded.provenance?.modelName == "RideClassifier")
  }
}

@Suite("ConnectivityCommand messages")
struct ConnectivityCommandTests {

  @Test("record command round-trips")
  func recordRoundTrip() {
    let command = ConnectivityCommand.record(true)
    let decoded = ConnectivityCommand(message: command.message)
    guard case .record(let value) = decoded else {
      Issue.record("Expected .record")
      return
    }
    #expect(value == true)
  }

  @Test("motion command round-trips")
  func motionRoundTrip() throws {
    let data = MotionData(device: "watch", timestamp: Date(), data: [])
    let command = ConnectivityCommand.motion(try data.encode())
    let decoded = ConnectivityCommand(message: command.message)
    guard case .motion(let payload) = decoded else {
      Issue.record("Expected .motion")
      return
    }
    let roundTripped = try MotionData.decode(payload)
    #expect(roundTripped.device == "watch")
  }

  @Test("unknown message decodes to nil")
  func unknownMessage() {
    #expect(ConnectivityCommand(message: ["bogus": 1]) == nil)
  }
}
