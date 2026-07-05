//
//  MotionLabelSource.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation

/// Provenance of a window's label. Training exports must be able to tell
/// model output apart from human-verified ground truth.
public enum MotionLabelSource: Codable, Hashable, Sendable {
  /// Label was set or confirmed by a person.
  case human
  /// Label was produced by a classifier and has not been verified.
  case predicted(model: String, probability: Double)

  public var isHuman: Bool {
    if case .human = self { return true }
    return false
  }

  public var probability: Double? {
    if case .predicted(_, let probability) = self { return probability }
    return nil
  }

  public var modelName: String? {
    if case .predicted(let model, _) = self { return model }
    return nil
  }
}
