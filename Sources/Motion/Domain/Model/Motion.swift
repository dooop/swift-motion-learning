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
  /// Event markers set live during recording or edited in the chart.
  public var markers: [Date]
  public var provenance: RecordingProvenance?

  public init(
    id: UUID,
    timestamp: Date,
    title: String? = nil,
    data: [MotionData] = [],
    markers: [Date] = [],
    provenance: RecordingProvenance? = nil
  ) {
    self.id = id
    self.timestamp = timestamp
    self.title = title
    self.data = data
    self.markers = markers
    self.provenance = provenance
  }

  // Payloads recorded before `markers`/`provenance` existed must keep decoding.
  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.id = try container.decode(UUID.self, forKey: .id)
    self.timestamp = try container.decode(Date.self, forKey: .timestamp)
    self.title = try container.decodeIfPresent(String.self, forKey: .title)
    self.data = try container.decode([MotionData].self, forKey: .data)
    self.markers = try container.decodeIfPresent([Date].self, forKey: .markers) ?? []
    self.provenance = try container.decodeIfPresent(
      RecordingProvenance.self, forKey: .provenance)
  }

  public func encode() throws -> Data {
    try PropertyListEncoder().encode(self)
  }

  public static func decode(_ data: Data) throws -> Motion {
    try PropertyListDecoder().decode(Motion.self, from: data)
  }
}
