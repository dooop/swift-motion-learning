//
//  Motion.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import Foundation

public struct Motion: Identifiable, Codable, Sendable {
  public let id: UUID
  public let timestamp: Date
  public var title: String?
  public var data: [MotionData]

  public init(id: UUID, timestamp: Date, title: String? = nil, data: [MotionData] = []) {
    self.id = id
    self.timestamp = timestamp
    self.title = title
    self.data = data
  }

  func encode() -> Data {
    let data = try! PropertyListEncoder.init().encode(self)
    return data
  }

  static func decode(_ data: Data) -> Motion {
    let motion = try! PropertyListDecoder.init().decode(Motion.self, from: data)
    return motion
  }
}
