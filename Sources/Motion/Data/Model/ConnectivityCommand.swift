//
//  ConnectivityCommand.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 01.03.26.
//

import Foundation

public enum ConnectivityCommand: Sendable {
  case record(Bool)
  case motion(Data)

  public init?(message: [String: Any]) {
    if let value = message[Connectivity.record.command] as? Bool {
      self = .record(value)
      return
    }

    if let value = message[Connectivity.motion.command] as? Data {
      self = .motion(value)
      return
    }

    return nil
  }

  public var message: [String: Any] {
    switch self {
    case .record(let value):
      return [Connectivity.record.command: value]
    case .motion(let value):
      return [Connectivity.motion.command: value]
    }
  }
}
