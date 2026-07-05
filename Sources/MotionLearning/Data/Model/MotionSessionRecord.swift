//
//  MotionSessionRecord.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation
import Motion
import SwiftData

@Model
final class MotionSessionRecord {
  @Attribute(.unique) var id: UUID
  var timestamp: Date
  var title: String?
  var markers: [Date] = []
  // Recording provenance so exported training data stays reproducible.
  var sampleInterval: Double?
  var windowDuration: Double?
  var provenanceDevice: String?
  var appVersion: String?
  var modelName: String?
  @Relationship(deleteRule: .cascade, inverse: \MotionWindowRecord.session)
  var data: [MotionWindowRecord]

  init(
    id: UUID,
    timestamp: Date,
    title: String?,
    markers: [Date] = [],
    provenance: RecordingProvenance? = nil,
    data: [MotionWindowRecord]
  ) {
    self.id = id
    self.timestamp = timestamp
    self.title = title
    self.markers = markers
    self.data = data
    apply(provenance: provenance)
  }

  var provenance: RecordingProvenance? {
    guard let sampleInterval, let windowDuration else { return nil }
    return RecordingProvenance(
      sampleInterval: sampleInterval,
      windowDuration: windowDuration,
      device: provenanceDevice ?? Device.current.name,
      appVersion: appVersion,
      modelName: modelName)
  }

  func apply(provenance: RecordingProvenance?) {
    sampleInterval = provenance?.sampleInterval
    windowDuration = provenance?.windowDuration
    provenanceDevice = provenance?.device
    appVersion = provenance?.appVersion
    modelName = provenance?.modelName
  }
}
