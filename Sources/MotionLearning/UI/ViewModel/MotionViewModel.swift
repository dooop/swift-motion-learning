//
//  MotionViewModel.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import Foundation
import Motion
import Observation

@MainActor
@Observable
final class MotionViewModel {
  let configuration: MotionLearningConfiguration
  private let motionService: MotionService

  var syncWatch = false
  var connectivityAvailable = false
  var summaries: [MotionSessionSummary] = []
  /// History filter: only show sessions with unlabeled or unverified windows.
  var showOnlyNeedsReview = false
  var motionsStart = Date.now.addingTimeInterval(-(60 * 60 * 24)) {
    didSet { fetchSummaries() }
  }
  var motionsEnd = Date.now.addingTimeInterval(60 * 60 * 4) {
    didSet { fetchSummaries() }
  }

  private(set) var predicting = false
  private var predictionTask: Task<Motion, Never>?

  // Delegate directly to the service — @Observable tracks the source property
  var recording: Bool { motionService.recording }
  var recordingStart: Date? { motionService.recordingStart }
  var soundOn: Bool { motionService.soundOn }
  var currentRecording: Motion? { motionService.currentRecording }
  var storageWarning: String? {
    motionService.storageState == .persistent ? nil : configuration.ui.storageWarningText
  }
  var errorMessage: String? {
    get { motionService.lastErrorMessage }
    set { motionService.lastErrorMessage = newValue }
  }

  var filteredSummaries: [MotionSessionSummary] {
    showOnlyNeedsReview ? summaries.filter(\.needsReview) : summaries
  }

  init(
    configuration: MotionLearningConfiguration = MotionLearningConfiguration(),
    service: MotionService? = nil
  ) {
    self.configuration = configuration
    self.motionService = service ?? MotionService(configuration: configuration)
    self.syncWatch = configuration.recording.syncWatchByDefault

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

  /// Marks a live event while recording (drives marker-based labeling).
  func markEvent() {
    motionService.markEvent()
  }

  func fetchSummaries() {
    Task { [weak self] in
      guard let self else { return }
      summaries = await motionService.fetchSummaries(from: motionsStart, to: motionsEnd)
    }
  }

  func loadMotion(id: UUID) async -> Motion? {
    await motionService.fetchMotion(id: id)
  }

  func saveMotion(_ motion: Motion) {
    Task { [weak self] in
      guard let self else { return }
      await motionService.saveMotion(motion)
      fetchSummaries()
    }
  }

  /// In-place label/marker/title update — no sample rewrite.
  func updateLabels(_ motion: Motion) {
    Task { [weak self] in
      guard let self else { return }
      await motionService.updateLabels(motion)
      fetchSummaries()
    }
  }

  func deleteMotion(_ motion: Motion) {
    deleteSession(id: motion.id)
  }

  func deleteSession(id: UUID) {
    Task { [weak self] in
      guard let self else { return }
      await motionService.deleteMotion(id: id)
      fetchSummaries()
    }
  }

  /// One CSV for the whole session, ready for Create ML.
  func shareMotion(_ motion: Motion) async -> [URL] {
    do {
      return [try await ExportMotionCSVUseCase(motion: motion).execute()]
    } catch {
      errorMessage = "Export failed: \(error.localizedDescription)"
      return []
    }
  }

  /// Exports every session in the selected date range (one CSV each).
  func exportSessions() async -> [URL] {
    let motions = await motionService.fetchMotions(from: motionsStart, to: motionsEnd)
    var urls: [URL] = []
    for motion in motions {
      do {
        urls.append(try await ExportMotionCSVUseCase(motion: motion).execute())
      } catch {
        errorMessage = "Export failed: \(error.localizedDescription)"
      }
    }
    return urls
  }

  func turnSoundOn(_ on: Bool) {
    TurnSoundOnUseCase(service: motionService).execute(on)
  }

  func predictMotion(_ motion: Motion, mode: PredictionMode) async -> Motion {
    predictionTask?.cancel()
    predicting = true
    defer { predicting = false }
    let service = motionService
    let task = Task { await service.predictMotion(motion, mode: mode) }
    predictionTask = task
    return await task.value
  }

  func cancelPrediction() {
    predictionTask?.cancel()
  }
}
