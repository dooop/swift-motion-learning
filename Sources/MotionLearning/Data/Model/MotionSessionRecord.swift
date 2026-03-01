//
//  MotionSessionRecord.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation
import SwiftData

@Model
final class MotionSessionRecord {
  @Attribute(.unique) var id: UUID
  var timestamp: Date
  var title: String?
  @Relationship(deleteRule: .cascade, inverse: \MotionWindowRecord.session)
  var data: [MotionWindowRecord]

  init(id: UUID, timestamp: Date, title: String?, data: [MotionWindowRecord]) {
    self.id = id
    self.timestamp = timestamp
    self.title = title
    self.data = data
  }
}
