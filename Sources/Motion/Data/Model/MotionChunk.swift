//
//  MotionChunk.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation

public struct MotionChunk: Sendable {
  /// Wall-clock start of the window (derived from the first sample).
  public let timestamp: Date
  public let samples: [MotionSensorData]

  public init(timestamp: Date, samples: [MotionSensorData]) {
    self.timestamp = timestamp
    self.samples = samples
  }
}
