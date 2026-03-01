//
//  MotionService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import CoreMotion
import MotionRecorder

@MainActor
class MotionService {

  static let shared = MotionService()

  private init() {
    connectivity.delegate = self
  }

  private(set) var configuration = MotionLearningConfiguration()

  private lazy var recorder: MotionRecorder = {
    let recorder = MotionRecorder(self)
    recorder.$recording.assign(to: &$recording)
    return recorder
  }()

  private lazy var player: AudioPlayer = {
    return AudioPlayer()
  }()

  private lazy var repository: MotionRepository = {
    return MotionRepository()
  }()

  private lazy var classifier: MotionClassifier = {
    return MotionClassifier(configuration: configuration.classifier)
  }()

  private lazy var connectivity: WatchConnectivityService = {
    return WatchConnectivityService.shared
  }()

  @Published var soundOn = false
  @Published private(set) var recording = false
  @Published private(set) var currentRecording: Motion?

  func configure(_ configuration: MotionLearningConfiguration) {
    self.configuration = configuration
    classifier.updateConfiguration(configuration.classifier)
  }

  func startRecording() {
    guard !recording else { return }
    currentRecording = Motion(
      id: UUID(),
      timestamp: Date(),
      title: nil,
      data: [])
    recorder.start()
  }

  func stopRecording() {
    guard recording else { return }
    recorder.stop()
  }

  func fetchMotions(from startDate: Date, to endDate: Date) -> [Motion] {
    return repository.fetchMotions(from: startDate, to: endDate)
  }

  func saveMotion(_ motion: Motion) {
    repository.saveMotion(motion)
    if motion.id == currentRecording?.id {
      recorder.stop()
      currentRecording = nil
    }
  }

  func deleteMotion(_ motion: Motion) {
    repository.deleteMotion(motion)
    if motion.id == currentRecording?.id {
      recorder.stop()
      currentRecording = nil
    }
  }

  func predictMotion(_ motion: Motion, mode: PredictionMode) -> Motion {
    var new = motion
    for (index, data) in motion.data.enumerated() {
      let prediction = classifier.predict(motion: data, mode: mode)
      new.data[index].label = prediction?.label
    }
    return new
  }
}

extension MotionService: MotionRecorderDelegate {
  nonisolated func motionDataRecorded(_ data: [CMDeviceMotion]) {
    let sensorData = data.map {
      MotionSensorData(
        id: UUID(),
        timestamp: $0.timestamp,
        accelerationX: $0.userAcceleration.x,
        accelerationY: $0.userAcceleration.y,
        accelerationZ: $0.userAcceleration.z,
        rotationX: $0.rotationRate.x,
        rotationY: $0.rotationRate.y,
        rotationZ: $0.rotationRate.z)
    }

    Task { @MainActor in
      if soundOn {
        player.playSystemSound()
      }
      var motionData = MotionData(
        label: nil,
        device: Device.current.name,
        timestamp: Date(),
        data: sensorData)
      motionData.label =
        classifier.predict(motion: motionData, mode: configuration.defaultMode)?.label
      currentRecording?.data.append(motionData)
    }
  }
}

extension MotionService: WatchConnectivityDelegate {
  nonisolated func watchConnectivityReceived(message: [String: Any]) {
    let recordCommand = message[Connectivity.record.command] as? Bool
    let motionPayload = message[Connectivity.motion.command] as? Data

    Task { @MainActor in
      if let recordCommand {
        recordCommand ? startRecording() : stopRecording()
        return
      }

      guard let motionPayload else { return }
      let motion = MotionData.decode(motionPayload)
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
