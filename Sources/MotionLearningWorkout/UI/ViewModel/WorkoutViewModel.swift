//
//  WorkoutViewModel.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 09.05.23.
//

import Combine
import Foundation
import Motion

@MainActor
final class WorkoutViewModel: ObservableObject {
  private let workout: Workout
  private let connectivity: WatchConnectivityService
  private var connectivityTask: Task<Void, Never>?

  @Published var recording = false
  @Published var motion: Motion?
  @Published var connectivityEnabled = false
  @Published var connectivityAvailable = false
  @Published var syncing = false

  init(
    configuration: MotionLearningWorkoutConfiguration = MotionLearningWorkoutConfiguration(),
    connectivity: WatchConnectivityService = WatchConnectivityService()
  ) {
    self.workout = Workout(configuration: configuration)
    self.connectivity = connectivity
    self.connectivityEnabled = configuration.syncPhoneByDefault

    workout.$recording.assign(to: &$recording)
    workout.$motion.assign(to: &$motion)

    Task { [weak self] in
      guard let self else { return }
      connectivityAvailable = await connectivity.available
    }
    startListeningToConnectivity()
  }

  deinit {
    connectivityTask?.cancel()
  }

  func startWorkout() {
    guard !recording else { return }

    workout.start()
    if connectivityEnabled && connectivityAvailable {
      Task { _ = await connectivity.send(.record(true)) }
    }
  }

  func stopWorkout() {
    guard recording else { return }

    workout.stop()
    if connectivityEnabled && connectivityAvailable {
      Task { _ = await connectivity.send(.record(false)) }
    }
  }

  func syncMotion() {
    guard !syncing else { return }
    syncing = true

    Task { [weak self] in
      guard let self else { return }
      for data in workout.motion?.data ?? [] {
        if Task.isCancelled { break }
        guard let encoded = try? data.encode() else { continue }
        _ = await connectivity.send(.motion(encoded))
      }
      syncing = false
    }
  }

  func deleteMotion() {
    workout.stop()
    workout.motion = nil
  }

  private func startListeningToConnectivity() {
    connectivityTask?.cancel()
    connectivityTask = Task { [weak self] in
      guard let self else { return }
      let stream = await connectivity.incomingCommands()
      for await command in stream {
        if Task.isCancelled { break }
        await apply(command)
      }
    }
  }

  private func apply(_ command: ConnectivityCommand) async {
    switch command {
    case .record(let shouldRecord):
      shouldRecord ? startWorkout() : stopWorkout()
    case .motion:
      break
    }
  }
}
