//
//  MotionSampleRecord.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation
import SwiftData

@Model
final class MotionSampleRecord {
  var id: UUID
  var timestamp: TimeInterval
  var accelerationX: Double
  var accelerationY: Double
  var accelerationZ: Double
  var rotationX: Double
  var rotationY: Double
  var rotationZ: Double
  var window: MotionWindowRecord?

  init(
    id: UUID,
    timestamp: TimeInterval,
    accelerationX: Double,
    accelerationY: Double,
    accelerationZ: Double,
    rotationX: Double,
    rotationY: Double,
    rotationZ: Double,
    window: MotionWindowRecord? = nil
  ) {
    self.id = id
    self.timestamp = timestamp
    self.accelerationX = accelerationX
    self.accelerationY = accelerationY
    self.accelerationZ = accelerationZ
    self.rotationX = rotationX
    self.rotationY = rotationY
    self.rotationZ = rotationZ
    self.window = window
  }
}
