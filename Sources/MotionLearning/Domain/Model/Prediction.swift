//
//  Prediction.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 10.09.23.
//

import Foundation

public struct Prediction: Sendable {
  public let mode: PredictionMode
  public let label: String
  public let probability: Double
  /// Resource name of the CoreML model that produced this prediction.
  public let modelName: String

  public init(mode: PredictionMode, label: String, probability: Double, modelName: String) {
    self.mode = mode
    self.label = label
    self.probability = probability
    self.modelName = modelName
  }
}
