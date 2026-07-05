//
//  AudioPlayer.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 04.04.23.
//

import AVFoundation
import os

#if os(watchOS)
  import WatchKit
#endif

class AudioPlayer {
  private static let logger = Logger(
    subsystem: "swift-motion-learning", category: "AudioPlayer")

  var player: AVAudioPlayer?

  #if os(iOS)
    func playSystemSound(soundID: SystemSoundID = 1016) {
      AudioServicesPlaySystemSound(soundID)
    }
  #elseif os(watchOS)
    func playSystemSound() {
      WKInterfaceDevice.current().play(.click)
    }
  #else
    func playSystemSound() {
    }
  #endif

  func playSoundFromURL(url: URL) {
    do {
      player = try AVAudioPlayer(contentsOf: url)
      player?.play()
    } catch {
      Self.logger.error("Playing sound from URL failed: \(error.localizedDescription)")
    }
  }
}
