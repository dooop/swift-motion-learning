//
//  MotionRecorderConfiguration.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation

public struct MotionRecorderConfiguration: Sendable {
  public var sampleInterval: TimeInterval
  public var windowDuration: TimeInterval

  public init(sampleInterval: TimeInterval = 0.02, windowDuration: TimeInterval = 1.0) {
    self.sampleInterval = sampleInterval
    self.windowDuration = windowDuration
  }
}
