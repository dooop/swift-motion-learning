//
//  MotionViewModel.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import Combine
import Foundation
import Motion

@MainActor
final class MotionViewModel: ObservableObject {
  let configuration: MotionLearningConfiguration
  private let motionService: MotionService

  @Published var recording = false
  @Published var soundOn = false
  @Published var syncWatch = false
  @Published var connectivityAvailable = false
  @Published var currentRecording: Motion?
  @Published var motions: [Motion] = []
  @Published var motionsStart = Date.now.addingTimeInterval(-(60 * 60 * 24)) {
    didSet { fetchMotions() }
  }
  @Published var motionsEnd = Date.now.addingTimeInterval(60 * 60 * 4) {
    didSet { fetchMotions() }
  }

  init(
    configuration: MotionLearningConfiguration = MotionLearningConfiguration(),
    service: MotionService? = nil
  ) {
    self.configuration = configuration
    self.motionService = service ?? MotionService(configuration: configuration)
    self.syncWatch = configuration.recording.syncWatchByDefault
    self.soundOn = configuration.recording.soundOnByDefault

    motionService.$recording.assign(to: &$recording)
    motionService.$soundOn.assign(to: &$soundOn)
    motionService.$currentRecording.assign(to: &$currentRecording)

    Task { [weak self] in
      guard let self else { return }
      connectivityAvailable = await motionService.connectivityAvailable
    }
  }

  func startRecording() {
    motionService.startRecording()
    if syncWatch && connectivityAvailable {
      Task {
        await motionService.sendConnectivityCommand(.record(true))
      }
    }
  }

  func stopRecording() {
    motionService.stopRecording()
    if syncWatch && connectivityAvailable {
      Task {
        await motionService.sendConnectivityCommand(.record(false))
      }
    }
  }

  func fetchMotions() {
    Task { [weak self] in
      guard let self else { return }
      motions = await motionService.fetchMotions(from: motionsStart, to: motionsEnd)
    }
  }

  func saveMotion(_ motion: Motion) {
    Task { [weak self] in
      guard let self else { return }
      await motionService.saveMotion(motion)
      motions = await motionService.fetchMotions(from: motionsStart, to: motionsEnd)
    }
  }

  func deleteMotion(_ motion: Motion) {
    Task { [weak self] in
      guard let self else { return }
      await motionService.deleteMotion(motion)
      motions = await motionService.fetchMotions(from: motionsStart, to: motionsEnd)
    }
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
    TurnSoundOnUseCase(service: motionService).execute(on)
  }

  func predictMotion(_ motion: Motion, mode: PredictionMode) async -> Motion {
    await motionService.predictMotion(motion, mode: mode)
  }
}
