//
//  Connectivity.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 28.02.26.
//

import Foundation

public enum Connectivity: String, Sendable {
  case record
  case motion

  public var command: String { rawValue }
}
