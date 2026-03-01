//
//  MotionWindowRecord.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation
import SwiftData

@Model
final class MotionWindowRecord {
  var label: String?
  var device: String
  var timestamp: Date
  @Relationship(deleteRule: .cascade, inverse: \MotionSampleRecord.window)
  var sensorData: [MotionSampleRecord]
  var session: MotionSessionRecord?

  init(
    label: String?,
    device: String,
    timestamp: Date,
    sensorData: [MotionSampleRecord],
    session: MotionSessionRecord? = nil
  ) {
    self.label = label
    self.device = device
    self.timestamp = timestamp
    self.sensorData = sensorData
    self.session = session
  }
}
