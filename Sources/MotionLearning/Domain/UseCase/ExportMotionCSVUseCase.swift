//
//  ExportMotionCSVUseCase.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation
import Motion

/// Writes one CSV per session (not per window) in a shape that Create ML
/// can consume directly: every row is a sample, annotated with its window,
/// label, and label provenance.
struct ExportMotionCSVUseCase: Sendable {
  let motion: Motion

  static let header = [
    "window_index", "window_id", "window_start", "label", "label_source",
    "label_probability", "label_model", "device", "sample_index", "sample_time",
    "acceleration_x", "acceleration_y", "acceleration_z",
    "rotation_x", "rotation_y", "rotation_z",
  ].joined(separator: ",")

  func execute() async throws -> URL {
    let fileURL = URL.temporaryDirectory.appendingPathComponent(fileName)
    try makeCSV().write(to: fileURL, atomically: true, encoding: .utf8)
    return fileURL
  }

  var fileName: String {
    // No colons — ISO8601 timestamps break when files leave APFS.
    let date = motion.timestamp.formatted(
      Date.ISO8601FormatStyle(timeZone: .current)
        .year().month().day()
        .dateTimeSeparator(.standard)
        .time(includingFractionalSeconds: false)
    ).replacingOccurrences(of: ":", with: "-")
    let title = (motion.title ?? "session")
      .replacingOccurrences(of: "[^A-Za-z0-9_-]+", with: "-", options: .regularExpression)
    return "\(title)_\(date).csv"
  }

  func makeCSV() -> String {
    var rows: [String] = [Self.header]
    let windowStartFormat = Date.ISO8601FormatStyle().time(includingFractionalSeconds: true)

    for (windowIndex, window) in motion.data.enumerated() {
      let source: String
      let probability: String
      let model: String
      switch window.labelSource {
      case .human:
        source = "human"
        probability = ""
        model = ""
      case .predicted(let modelName, let value):
        source = "predicted"
        probability = "\(value)"
        model = modelName
      case nil:
        source = ""
        probability = ""
        model = ""
      }
      let windowStart = window.timestamp.formatted(windowStartFormat)

      for (sampleIndex, sample) in window.formatTimestamps().enumerated() {
        rows.append(
          [
            "\(windowIndex)", window.id.uuidString, windowStart,
            window.label ?? "", source, probability, model, window.device,
            "\(sampleIndex)", "\(sample.timestamp)",
            "\(sample.accelerationX)", "\(sample.accelerationY)", "\(sample.accelerationZ)",
            "\(sample.rotationX)", "\(sample.rotationY)", "\(sample.rotationZ)",
          ].joined(separator: ","))
      }
    }
    return rows.joined(separator: "\n") + "\n"
  }
}
