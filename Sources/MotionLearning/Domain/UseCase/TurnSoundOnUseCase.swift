//
//  TurnSoundOnUseCase.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.04.23.
//

import Foundation

@MainActor
struct TurnSoundOnUseCase {
  let service: MotionService

  func execute(_ on: Bool) {
    service.turnSoundOn(on)
  }
}
