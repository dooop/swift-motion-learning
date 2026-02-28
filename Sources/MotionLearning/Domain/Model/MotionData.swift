//
//  MotionData.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import CoreMotion
import Foundation

struct MotionData: Codable, Sendable {
  var label: String?
  let device: String
  let timestamp: Date
  let data: [MotionSensorData]

  func encode() -> Data {
    let data = try! PropertyListEncoder.init().encode(self)
    return data
  }

  static func decode(_ data: Data) -> MotionData {
    let motion = try! PropertyListDecoder.init().decode(MotionData.self, from: data)
    return motion
  }
}

extension MotionData {
  func formatTimestamps() -> [MotionSensorData] {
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

extension String {
  var motionDescription: String? {
    switch self {
    case "-1": return "Not Skating"
    case "0": return "Skating"
    case "1": return "Single Push"
    case "2": return "Double Push"
    default: return nil
    }
  }
}
