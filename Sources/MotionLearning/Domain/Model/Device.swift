//
//  Device.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 08.05.23.
//

import Foundation

enum Device: String, Sendable {
  case phone, watch

  var name: String {
    rawValue
  }

  static var current: Device {
    #if os(watchOS)
      return .watch
    #else
      return .phone
    #endif
  }
}
