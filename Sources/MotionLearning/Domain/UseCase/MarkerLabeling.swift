//
//  MarkerLabeling.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//
//  Pure marker <-> label conversion, extracted from the chart view so it can
//  be unit-tested and reused by the live event-marking flow.
//

import Foundation
import Motion

enum MarkerLabeling {
  /// Seeds chart markers from stored labels: a window labeled "2" gets two
  /// evenly spaced markers inside its time range.
  static func initialMarkers(
    for windows: [MotionData],
    windowDuration: TimeInterval,
    configuration: MotionLearningConfiguration
  ) -> [Date] {
    var markers: [Date] = []
    for window in windows {
      let count = configuration.markerCount(forStoredLabel: window.label)
      guard count > 0 else { continue }
      let start = window.timestamp
      let spacing = windowDuration / Double(count + 1)
      for index in 1...count {
        markers.append(start.addingTimeInterval(spacing * Double(index)))
      }
    }
    return markers.sorted()
  }

  /// Derives labels from marker counts per window. The result is treated as
  /// human ground truth — the user placed or confirmed every marker.
  static func relabel(
    windows: [MotionData],
    markers: [Date],
    sessionStart: Date,
    sessionEnd: Date,
    windowDuration: TimeInterval,
    configuration: MotionLearningConfiguration
  ) -> [MotionData] {
    let clamped = markers.filter { $0 >= sessionStart && $0 <= sessionEnd }.sorted()
    var labeled = windows
    for (index, window) in labeled.enumerated() {
      let start = window.timestamp
      let end = start.addingTimeInterval(windowDuration)
      let count = clamped.filter { $0 >= start && $0 < end }.count
      labeled[index].label = configuration.storedLabel(forMarkerCount: count)
      labeled[index].labelSource = .human
    }
    return labeled
  }
}
