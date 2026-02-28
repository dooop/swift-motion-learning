//
//  Motion.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import Foundation

struct Motion: Identifiable, Codable, Sendable {
  let id: UUID
  let timestamp: Date
  var title: String?
  var data: [MotionData] = []

  func encode() -> Data {
    let data = try! PropertyListEncoder.init().encode(self)
    return data
  }

  static func decode(_ data: Data) -> Motion {
    let motion = try! PropertyListDecoder.init().decode(Motion.self, from: data)
    return motion
  }
}
