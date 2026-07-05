//
//  MotionLearningConfigurationTests.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation
import Testing

@testable import MotionLearning

@Suite("Label option mapping")
struct MotionLearningConfigurationTests {
  let configuration = MotionLearningConfiguration(
    labelOptions: [
      .init(value: -1, storedLabel: "-1", displayName: "Unknown"),
      .init(value: 0, storedLabel: "0", displayName: "None"),
      .init(value: 1, storedLabel: "1", displayName: "Single"),
      .init(value: 2, storedLabel: "2", displayName: "Double"),
    ])

  @Test("stored label and value map both ways")
  func valueMapping() {
    #expect(configuration.storedLabel(forValue: 1) == "1")
    #expect(configuration.value(forStoredLabel: "2") == 2)
    #expect(configuration.displayName(forStoredLabel: "0") == "None")
  }

  @Test("unknown stored label falls back to range lower bound")
  func unknownLabel() {
    #expect(configuration.value(forStoredLabel: "99") == -1)
    #expect(configuration.value(forStoredLabel: nil) == -1)
  }

  @Test("out-of-range value clamps to nearest option")
  func nearestOption() {
    #expect(configuration.storedLabel(forValue: 10) == "2")
    #expect(configuration.storedLabel(forValue: -5) == "-1")
  }

  @Test("label value range spans configured options")
  func valueRange() {
    #expect(configuration.labelValueRange == -1...2)
  }

  @Test("marker count ignores negative label values")
  func markerCount() {
    #expect(configuration.markerCount(forStoredLabel: "-1") == 0)
    #expect(configuration.markerCount(forStoredLabel: "2") == 2)
    #expect(configuration.markerCount(forStoredLabel: nil) == 0)
  }

  @Test("marker count maps back to stored label, clamped to max option")
  func storedLabelForMarkerCount() {
    #expect(configuration.storedLabel(forMarkerCount: 0) == "0")
    #expect(configuration.storedLabel(forMarkerCount: 2) == "2")
    #expect(configuration.storedLabel(forMarkerCount: 7) == "2")
  }

  @Test("default mode resolves configured id and falls back to first mode")
  func defaultMode() {
    let prediction = MotionLearningConfiguration.Prediction(
      modes: [
        PredictionMode(id: "ride", title: "Ride"),
        PredictionMode(id: "push", title: "Push"),
      ],
      defaultModeID: "push")
    let configured = MotionLearningConfiguration(prediction: prediction)
    #expect(configured.defaultMode.id == "push")

    let fallback = MotionLearningConfiguration(
      prediction: .init(modes: [PredictionMode(id: "a", title: "A")], defaultModeID: "missing"))
    #expect(fallback.defaultMode.id == "a")
  }
}
