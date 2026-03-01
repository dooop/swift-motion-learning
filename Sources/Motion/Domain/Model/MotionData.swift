//
//  MotionData.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import Foundation

public struct MotionData: Codable, Sendable {
  public var label: String?
  public let device: String
  public let timestamp: Date
  public let data: [MotionSensorData]

  public init(label: String? = nil, device: String, timestamp: Date, data: [MotionSensorData]) {
    self.label = label
    self.device = device
    self.timestamp = timestamp
    self.data = data
  }

  public func encode() throws -> Data {
    try PropertyListEncoder().encode(self)
  }

  public static func decode(_ data: Data) throws -> MotionData {
    try PropertyListDecoder().decode(MotionData.self, from: data)
  }
}

extension MotionData {
  public func formatTimestamps() -> [MotionSensorData] {
    let start = data.first?.timestamp ?? 0
    return data.map { data in
      MotionSensorData(
        id: data.id,
        timestamp: (data.timestamp - start),
        accelerationX: data.accelerationX,
        accelerationY: data.accelerationY,
        accelerationZ: data.accelerationZ,
        rotationX: data.rotationX,
        rotationY: data.rotationY,
        rotationZ: data.rotationZ)
    }
  }

}
