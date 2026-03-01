//
//  Prediction.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 10.09.23.
//

import Foundation

struct Prediction: Sendable {
  let mode: PredictionMode
  let label: String
  let probability: Double
}
