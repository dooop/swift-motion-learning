//
//  PredictionMode.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation

public struct PredictionMode: Hashable, Sendable, Identifiable {
  public let id: String
  public let title: String

  public init(id: String, title: String) {
    self.id = id
    self.title = title
  }
}
