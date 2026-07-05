//
//  MotionData.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import Foundation

public struct MotionData: Identifiable, Codable, Sendable {
  public let id: UUID
  public var label: String?
  public var labelSource: MotionLabelSource?
  public let device: String
  public let timestamp: Date
  public let data: [MotionSensorData]

  public init(
    id: UUID = UUID(),
    label: String? = nil,
    labelSource: MotionLabelSource? = nil,
    device: String,
    timestamp: Date,
    data: [MotionSensorData]
  ) {
    self.id = id
    self.label = label
    self.labelSource = labelSource
    self.device = device
    self.timestamp = timestamp
    self.data = data
  }

  // Payloads recorded before `id`/`labelSource` existed must keep decoding.
  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
    self.label = try container.decodeIfPresent(String.self, forKey: .label)
    self.labelSource = try container.decodeIfPresent(MotionLabelSource.self, forKey: .labelSource)
    self.device = try container.decode(String.self, forKey: .device)
    self.timestamp = try container.decode(Date.self, forKey: .timestamp)
    self.data = try container.decode([MotionSensorData].self, forKey: .data)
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

  /// Wall-clock duration covered by the samples in this window.
  public var sampledDuration: TimeInterval {
    guard let first = data.first?.timestamp, let last = data.last?.timestamp else { return 0 }
    return last - first
  }
}
