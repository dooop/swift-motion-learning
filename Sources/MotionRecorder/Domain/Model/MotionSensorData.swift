//
//  MotionSensorData.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 03.04.23.
//

import Foundation

public struct MotionSensorData: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public let timestamp: TimeInterval
  public let accelerationX: Double
  public let accelerationY: Double
  public let accelerationZ: Double
  public let rotationX: Double
  public let rotationY: Double
  public let rotationZ: Double

  public init(
    id: UUID, timestamp: TimeInterval, accelerationX: Double, accelerationY: Double,
    accelerationZ: Double, rotationX: Double, rotationY: Double, rotationZ: Double
  ) {
    self.id = id
    self.timestamp = timestamp
    self.accelerationX = accelerationX
    self.accelerationY = accelerationY
    self.accelerationZ = accelerationZ
    self.rotationX = rotationX
    self.rotationY = rotationY
    self.rotationZ = rotationZ
  }
}
