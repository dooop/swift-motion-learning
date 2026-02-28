//
//  Prediction.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 10.09.23.
//

import Foundation

struct Prediction: Sendable {
  enum Mode: Sendable {
    case skate, push
  }
  let mode: Mode
  let label: String
  let probability: Double
}
