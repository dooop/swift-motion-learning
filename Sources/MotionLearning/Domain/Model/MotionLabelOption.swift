//
//  MotionLabelOption.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation

public struct MotionLabelOption: Hashable, Sendable {
  public let value: Int
  public let storedLabel: String
  public let displayName: String

  public init(value: Int, storedLabel: String, displayName: String) {
    self.value = value
    self.storedLabel = storedLabel
    self.displayName = displayName
  }
}
