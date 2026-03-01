//
//  Device.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 08.05.23.
//

import Foundation

public enum Device: String, Sendable {
  case phone, watch

  public var name: String {
    rawValue
  }

  public static var current: Device {
    #if os(watchOS)
      return .watch
    #else
      return .phone
    #endif
  }
}
