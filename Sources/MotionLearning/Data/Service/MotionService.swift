//
//  MotionService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import Foundation
import Motion
import Observation
import os

@MainActor
@Observable
final class MotionService {
  private static let logger = Logger(
    subsystem: "swift-motion-learning", category: "MotionService")

  private(set) var configuration: MotionLearningConfiguration
  private let recorder: MotionRecordingService
  private let player: AudioPlayer
  private let repository: MotionRepository
  private let classifier: MotionClassifying
  private let connectivity: WatchConnectivityService

  private var recordingTask: Task<Void, Never>?
  private var connectivityTask: Task<Void, Never>?
  /// Dedup keys (timestamp+device) of windows already in `currentRecording`,
  /// so incoming watch payloads don't require an O(n) scan per window.
  private var receivedWindowKeys: Set<String> = []

  var soundOn: Bool
  private(set) var recording = false
  private(set) var recordingStart: Date?
  private(set) var currentRecording: Motion?
  private(set) var storageState: MotionStorageState = .persistent
  /// Last persistence/sync failure, surfaced to the UI. Cleared on dismiss.
  var lastErrorMessage: String?

  init(
    configuration: MotionLearningConfiguration = MotionLearningConfiguration(),
    classifier: MotionClassifying? = nil
  ) {
    self.configuration = configuration
    self.recorder = MotionRecordingService(
      configuration: MotionRecorderConfiguration(
        sampleInterval: configuration.recording.sampleInterval,
        windowDuration: configuration.recording.windowDuration)
    )
    self.player = AudioPlayer()
    let repository = MotionRepository(storage: configuration.storage)
    self.repository = repository
    self.classifier = classifier ?? MotionClassifier(configuration: configuration.classifier)
    self.connectivity = WatchConnectivityService()
    self.soundOn = configuration.recording.soundOnByDefault
    self.storageState = repository.storageState
    startListeningToConnectivity()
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
    let start = Date()
    currentRecording = Motion(
      id: UUID(),
      timestamp: start,
      title: nil,
      data: [],
      markers: [],
      provenance: RecordingProvenance(
        sampleInterval: configuration.recording.sampleInterval,
        windowDuration: configuration.recording.windowDuration,
        modelName: configuration.classifier.modelResourceNameByModeID[
          configuration.defaultMode.id]))
    receivedWindowKeys.removeAll()
    recording = true
    recordingStart = start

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
    recordingStart = nil

    Task {
      await recorder.stop()
    }
    // Windows were persisted incrementally; flush title/markers.
    if let motion = currentRecording, !motion.data.isEmpty {
      persistSessionMetadata(motion)
    }
  }

  /// Marks a live event (e.g. "push happened now") while recording. Markers
  /// become draggable chart markers and drive marker-based relabeling.
  func markEvent() {
    guard recording, currentRecording != nil else { return }
    currentRecording?.markers.append(Date())
  }

  func fetchMotions(from startDate: Date, to endDate: Date) async -> [Motion] {
    do {
      return try await repository.fetchMotions(from: startDate, to: endDate)
    } catch {
      report(error, context: "Loading sessions failed")
      return []
    }
  }

  func fetchSummaries(from startDate: Date, to endDate: Date) async -> [MotionSessionSummary] {
    do {
      return try await repository.fetchSummaries(from: startDate, to: endDate)
    } catch {
      report(error, context: "Loading history failed")
      return []
    }
  }

  func fetchMotion(id: UUID) async -> Motion? {
    do {
      return try await repository.fetchMotion(id: id)
    } catch {
      report(error, context: "Loading session failed")
      return nil
    }
  }

  func saveMotion(_ motion: Motion) async {
    if motion.id == currentRecording?.id {
      stopRecording()
    }
    do {
      try await repository.saveMotion(motion)
      if motion.id == currentRecording?.id {
        currentRecording = motion
      }
    } catch {
      report(error, context: "Saving session failed")
    }
  }

  func deleteMotion(_ motion: Motion) async {
    await deleteMotion(id: motion.id)
  }

  func deleteMotion(id: UUID) async {
    if id == currentRecording?.id {
      stopRecording()
      currentRecording = nil
    }
    do {
      try await repository.deleteMotion(id: id)
    } catch {
      report(error, context: "Deleting session failed")
    }
  }

  /// Applies human-verified labels (and markers/title) in place — no sample
  /// rewrite, so relabeling stays fast for long sessions.
  func updateLabels(_ motion: Motion) async {
    do {
      try await repository.updateWindowLabels(
        sessionID: motion.id,
        updates: motion.data.map {
          WindowLabelUpdate(windowID: $0.id, label: $0.label, source: $0.labelSource)
        })
      try await repository.updateSession(
        id: motion.id, title: motion.title, markers: motion.markers)
      if motion.id == currentRecording?.id {
        currentRecording = motion
      }
    } catch {
      report(error, context: "Updating labels failed")
    }
  }

  func predict(window: MotionData, mode: PredictionMode) async -> Prediction? {
    await classifier.predict(motion: window, mode: mode)
  }

  func predictMotion(_ motion: Motion, mode: PredictionMode) async -> Motion {
    var new = motion
    for (index, data) in motion.data.enumerated() {
      if Task.isCancelled { break }
      let prediction = await classifier.predict(motion: data, mode: mode)
      new.data[index].label = prediction?.label
      new.data[index].labelSource = prediction.map {
        .predicted(model: $0.modelName, probability: $0.probability)
      }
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
    if let prediction = await classifier.predict(
      motion: motionData, mode: configuration.defaultMode)
    {
      motionData.label = prediction.label
      motionData.labelSource = .predicted(
        model: prediction.modelName, probability: prediction.probability)
    }
    guard recording, let motion = currentRecording else { return }
    currentRecording?.data.append(motionData)
    persist(window: motionData, of: motion)
  }

  /// Persists each window as it arrives so a crash or background kill can
  /// no longer lose an entire session.
  private func persist(window: MotionData, of motion: Motion) {
    Task { [weak self] in
      guard let self else { return }
      do {
        try await self.repository.appendWindow(window, to: motion)
      } catch {
        self.report(error, context: "Persisting recording failed")
      }
    }
  }

  private func persistSessionMetadata(_ motion: Motion) {
    Task { [weak self] in
      guard let self else { return }
      do {
        try await self.repository.updateSession(
          id: motion.id, title: motion.title, markers: motion.markers)
      } catch MotionRepositoryError.sessionNotFound {
        // No window was persisted yet — nothing to update.
      } catch {
        self.report(error, context: "Saving session failed")
      }
    }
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
      guard let motion = try? MotionData.decode(payload) else {
        Self.logger.error("Received motion payload could not be decoded.")
        return
      }
      let key = "\(motion.timestamp.timeIntervalSinceReferenceDate)-\(motion.device)"
      if currentRecording == nil {
        currentRecording = Motion(
          id: UUID(),
          timestamp: motion.timestamp,
          title: nil,
          data: [motion])
        receivedWindowKeys = [key]
      } else if !receivedWindowKeys.contains(key) {
        receivedWindowKeys.insert(key)
        currentRecording?.data.append(motion)
      } else {
        return
      }
      if let current = currentRecording {
        persist(window: motion, of: current)
      }
    }
  }

  private func report(_ error: Error, context: String) {
    Self.logger.error("\(context): \(error.localizedDescription)")
    lastErrorMessage = "\(context): \(error.localizedDescription)"
  }
}
