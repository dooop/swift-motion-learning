//
//  MotionViewModel.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import Combine
import Foundation
import MotionRecorder

@MainActor
class MotionViewModel: ObservableObject {

  let configuration: MotionLearningConfiguration
  private let motionService = MotionService.shared

  @Published var recording = false
  @Published var soundOn = false
  @Published var currentRecording: Motion?
  @Published var motions: [Motion] = []
  @Published var motionsStart = Date.now.addingTimeInterval(-(60 * 60 * 24)) {
    didSet { fetchMotions() }
  }
  @Published var motionsEnd = Date.now.addingTimeInterval(60 * 60 * 4) {
    didSet { fetchMotions() }
  }

  init(configuration: MotionLearningConfiguration = MotionLearningConfiguration()) {
    self.configuration = configuration
    motionService.configure(configuration)
    motionService.$recording.assign(to: &$recording)
    motionService.$soundOn.assign(to: &$soundOn)
    motionService.$currentRecording.assign(to: &$currentRecording)
  }

  func startRecording() {
    motionService.startRecording()
  }

  func stopRecording() {
    motionService.stopRecording()
  }

  func fetchMotions() {
    motions = motionService.fetchMotions(from: motionsStart, to: motionsEnd)
  }

  func saveMotion(_ motion: Motion) {
    motionService.saveMotion(motion)
  }

  func deleteMotion(_ motion: Motion) {
    motionService.deleteMotion(motion)
  }

  func shareMotion(_ motion: Motion) -> [URL] {
    var urls: [URL] = []
    motion.data.forEach { data in
      let usecase = SaveMotionDataCSVUseCase(motionData: data)
      if let url = usecase.execute() {
        urls.append(url)
      }
    }
    return urls
  }

  func turnSoundOn(_ on: Bool) {
    TurnSoundOnUseCase().execute(on)
  }

  func predictMotion(_ motion: Motion, mode: PredictionMode) -> Motion {
    return motionService.predictMotion(motion, mode: mode)
  }
}
