//
//  MarkerLabelingTests.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation
import Motion
import Testing

@testable import MotionLearning

@Suite("Marker <-> label conversion")
struct MarkerLabelingTests {
  let configuration = MotionLearningConfiguration()
  let windowDuration = 1.0

  private func window(startingAt seconds: TimeInterval, label: String? = nil) -> MotionData {
    MotionData(
      label: label,
      device: "phone",
      timestamp: Date(timeIntervalSince1970: seconds),
      data: [])
  }

  @Test("labels seed evenly spaced markers")
  func initialMarkers() {
    let windows = [window(startingAt: 0, label: "2"), window(startingAt: 1, label: "0")]
    let markers = MarkerLabeling.initialMarkers(
      for: windows, windowDuration: windowDuration, configuration: configuration)

    // "2" -> two markers at 1/3 and 2/3 of the first window; "0" -> none.
    #expect(markers.count == 2)
    #expect(abs(markers[0].timeIntervalSince1970 - (1.0 / 3.0)) < 0.001)
    #expect(abs(markers[1].timeIntervalSince1970 - (2.0 / 3.0)) < 0.001)
  }

  @Test("relabel counts markers per window and marks them human")
  func relabel() {
    let windows = [window(startingAt: 0), window(startingAt: 1), window(startingAt: 2)]
    let markers = [
      Date(timeIntervalSince1970: 0.2),
      Date(timeIntervalSince1970: 0.8),
      Date(timeIntervalSince1970: 1.5),
    ]

    let relabeled = MarkerLabeling.relabel(
      windows: windows,
      markers: markers,
      sessionStart: Date(timeIntervalSince1970: 0),
      sessionEnd: Date(timeIntervalSince1970: 3),
      windowDuration: windowDuration,
      configuration: configuration)

    #expect(relabeled.map(\.label) == ["2", "1", "0"])
    #expect(relabeled.allSatisfy { $0.labelSource == .human })
  }

  @Test("markers outside the session bounds are ignored")
  func outOfBoundsMarkers() {
    let windows = [window(startingAt: 0)]
    let markers = [
      Date(timeIntervalSince1970: -5),
      Date(timeIntervalSince1970: 0.5),
      Date(timeIntervalSince1970: 100),
    ]

    let relabeled = MarkerLabeling.relabel(
      windows: windows,
      markers: markers,
      sessionStart: Date(timeIntervalSince1970: 0),
      sessionEnd: Date(timeIntervalSince1970: 1),
      windowDuration: windowDuration,
      configuration: configuration)

    #expect(relabeled.first?.label == "1")
  }
}
