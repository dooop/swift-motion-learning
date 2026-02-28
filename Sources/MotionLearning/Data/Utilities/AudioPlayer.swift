//
//  AudioPlayer.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 04.04.23.
//

import AVFoundation

class AudioPlayer {
  var player: AVAudioPlayer?

  #if os(iOS)
    func playSystemSound(soundID: SystemSoundID = 1016) {
      AudioServicesPlaySystemSound(soundID)
    }
  #else
    func playSystemSound() {
      // TODO: Play watch sound
    }
  #endif

  func playSoundFromURL(url: URL) {
    do {
      player = try AVAudioPlayer(contentsOf: url)
      player?.play()
    } catch {
      print("Error playing sound from URL: \(error.localizedDescription)")
    }
  }
}
