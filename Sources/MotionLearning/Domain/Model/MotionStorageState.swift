//
//  MotionStorageState.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

/// Health of the underlying SwiftData store. Anything but `.persistent`
/// must be surfaced to the user — recorded data would not survive a relaunch.
enum MotionStorageState: Equatable, Sendable {
  case persistent
  case inMemoryFallback
  case unavailable
}
