//
//  TurnSoundOnUseCase.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.04.23.
//

import Foundation

@MainActor
struct TurnSoundOnUseCase {
  func execute(_ on: Bool) {
    MotionService.shared.soundOn = on
  }
}
