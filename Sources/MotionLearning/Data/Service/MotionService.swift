//
//  MotionService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import Foundation
import Motion

@MainActor
final class MotionService {
  private(set) var configuration: MotionLearningConfiguration
  private let recorder: MotionRecordingService
  private let player: AudioPlayer
  private let repository: MotionRepository
  private let classifier: MotionClassifier
  private let connectivity: WatchConnectivityService

  private var recordingTask: Task<Void, Never>?
  private var connectivityTask: Task<Void, Never>?

  @Published var soundOn: Bool
  @Published private(set) var recording = false
  @Published private(set) var currentRecording: Motion?

  init(configuration: MotionLearningConfiguration = MotionLearningConfiguration()) {
    self.configuration = configuration
    self.recorder = MotionRecordingService(
      configuration: MotionRecorderConfiguration(
        sampleInterval: configuration.recording.sampleInterval,
        windowDuration: configuration.recording.windowDuration)
    )
    self.player = AudioPlayer()
    self.repository = MotionRepository(storage: configuration.storage)
    self.classifier = MotionClassifier(configuration: configuration.classifier)
    self.connectivity = WatchConnectivityService()
    self.soundOn = configuration.recording.soundOnByDefault
    startListeningToConnectivity()
  }

  deinit {
    recordingTask?.cancel()
    connectivityTask?.cancel()
  }

  func configure(_ configuration: MotionLearningConfiguration) {
    self.configuration = configuration
    self.soundOn = configuration.recording.soundOnByDefault
    Task {
      await classifier.updateConfiguration(configuration.classifier)
    }
  }

  func startRecording() {
    guard !recording else { return }
    currentRecording = Motion(
      id: UUID(),
      timestamp: Date(),
      title: nil,
      data: [])
    recording = true

    recordingTask?.cancel()
    recordingTask = Task { [weak self] in
      guard let self else { return }

      let stream = await recorder.updates()
      await recorder.start()

      for await chunk in stream {
        if Task.isCancelled { break }
        await process(chunk: chunk)
      }
    }
  }

  func stopRecording() {
    guard recording else { return }
    recordingTask?.cancel()
    recordingTask = nil
    recording = false

    Task {
      await recorder.stop()
    }
  }

  func fetchMotions(from startDate: Date, to endDate: Date) async -> [Motion] {
    await repository.fetchMotions(from: startDate, to: endDate)
  }

  func saveMotion(_ motion: Motion) async {
    await repository.saveMotion(motion)
    if motion.id == currentRecording?.id {
      stopRecording()
      currentRecording = nil
    }
  }

  func deleteMotion(_ motion: Motion) async {
    await repository.deleteMotion(motion)
    if motion.id == currentRecording?.id {
      stopRecording()
      currentRecording = nil
    }
  }

  func predictMotion(_ motion: Motion, mode: PredictionMode) async -> Motion {
    var new = motion
    for (index, data) in motion.data.enumerated() {
      let prediction = await classifier.predict(motion: data, mode: mode)
      new.data[index].label = prediction?.label
    }
    return new
  }

  func turnSoundOn(_ on: Bool) {
    soundOn = on
  }

  var connectivityAvailable: Bool {
    get async {
      await connectivity.available
    }
  }

  func sendConnectivityCommand(_ command: ConnectivityCommand) async {
    _ = await connectivity.send(command)
  }

  private func process(chunk: MotionChunk) async {
    if soundOn {
      player.playSystemSound()
    }

    var motionData = MotionData(
      label: nil,
      device: Device.current.name,
      timestamp: chunk.timestamp,
      data: chunk.samples)
    motionData.label =
      await classifier.predict(motion: motionData, mode: configuration.defaultMode)?.label
    currentRecording?.data.append(motionData)
  }

  private func startListeningToConnectivity() {
    connectivityTask?.cancel()
    connectivityTask = Task { [weak self] in
      guard let self else { return }
      let stream = await connectivity.incomingCommands()
      for await command in stream {
        if Task.isCancelled { break }
        await handle(command: command)
      }
    }
  }

  private func handle(command: ConnectivityCommand) async {
    switch command {
    case .record(let shouldRecord):
      shouldRecord ? startRecording() : stopRecording()

    case .motion(let payload):
      guard let motion = try? MotionData.decode(payload) else { return }
      if currentRecording == nil {
        currentRecording = Motion(
          id: UUID(),
          timestamp: motion.timestamp,
          title: nil,
          data: [motion])
      } else if currentRecording?.data.first(where: {
        $0.timestamp == motion.timestamp && $0.device == motion.device
      }) == nil {
        currentRecording?.data.append(motion)
      }
    }
  }
}
