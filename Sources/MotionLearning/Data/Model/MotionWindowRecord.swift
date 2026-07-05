//
//  MotionWindowRecord.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation
import Motion
import SwiftData

@Model
final class MotionWindowRecord {
  var id: UUID = UUID()
  var label: String?
  /// Raw `MotionLabelSource` discriminator ("human" / "predicted").
  var labelSourceRaw: String?
  var labelProbability: Double?
  var labelModelName: String?
  var device: String
  var timestamp: Date
  @Relationship(deleteRule: .cascade, inverse: \MotionSampleRecord.window)
  var sensorData: [MotionSampleRecord]
  var session: MotionSessionRecord?

  init(
    id: UUID = UUID(),
    label: String?,
    labelSource: MotionLabelSource? = nil,
    device: String,
    timestamp: Date,
    sensorData: [MotionSampleRecord],
    session: MotionSessionRecord? = nil
  ) {
    self.id = id
    self.label = label
    self.device = device
    self.timestamp = timestamp
    self.sensorData = sensorData
    self.session = session
    apply(labelSource: labelSource)
  }

  var labelSource: MotionLabelSource? {
    switch labelSourceRaw {
    case "human":
      return .human
    case "predicted":
      return .predicted(model: labelModelName ?? "unknown", probability: labelProbability ?? 0)
    default:
      return nil
    }
  }

  func apply(labelSource: MotionLabelSource?) {
    switch labelSource {
    case .human:
      labelSourceRaw = "human"
      labelProbability = nil
      labelModelName = nil
    case .predicted(let model, let probability):
      labelSourceRaw = "predicted"
      labelProbability = probability
      labelModelName = model
    case nil:
      labelSourceRaw = nil
      labelProbability = nil
      labelModelName = nil
    }
  }
}
