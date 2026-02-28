//
//  MotionSensorData.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 03.04.23.
//

import Foundation

struct MotionSensorData: Identifiable, Hashable, Codable, Sendable {
  let id: UUID
  let timestamp: TimeInterval
  let accelerationX: Double
  let accelerationY: Double
  let accelerationZ: Double
  let rotationX: Double
  let rotationY: Double
  let rotationZ: Double
}
