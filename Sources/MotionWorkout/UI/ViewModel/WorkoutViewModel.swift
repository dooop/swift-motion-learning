//
//  WorkoutViewModel.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 09.05.23.
//

import Foundation
import MotionRecorder

@MainActor
class WorkoutViewModel: ObservableObject {

  private let workout: Workout
  private let connectivityManager = WatchConnectivityService.shared

  @Published var recording = false
  @Published var motion: Motion?
  @Published var connectivity = false
  @Published var syncing = false

  init(configuration: MotionWorkoutConfiguration = MotionWorkoutConfiguration()) {
    self.workout = Workout(configuration: configuration)
    workout.$recording.assign(to: &$recording)
    workout.$motion.assign(to: &$motion)
    connectivityManager.delegate = self
  }

  func startWorkout() {
    guard !recording else {
      return
    }

    workout.start()
    if connectivity {
      connectivityManager.sendMessage([Connectivity.record.command: true])
    }
  }

  func stopWorkout() {
    guard recording else {
      return
    }

    workout.stop()
    if connectivity {
      connectivityManager.sendMessage([Connectivity.record.command: false])
    }
  }

  func syncMotion() {
    syncing = true
    Task {
      for data in self.workout.motion?.data ?? [] {
        await sendMotion(data: data)
      }
      DispatchQueue.main.async {
        self.syncing = false
      }
    }
  }

  private func sendMotion(data: MotionData) async {
    await withCheckedContinuation { continuation in
      self.connectivityManager.sendMessage([Connectivity.motion.command: data.encode()]) {
        success in
        print("Sent data \(success)")
        continuation.resume()
      }
    }
  }

  func deleteMotion() {
    workout.stop()
    workout.motion = nil
  }
}

extension WorkoutViewModel: WatchConnectivityDelegate {
  nonisolated func watchConnectivityReceived(message: [String: Any]) {
    let record = message[Connectivity.record.command] as? Bool
    Task { @MainActor in
      guard let record else {
        return
      }
      record ? self.startWorkout() : self.stopWorkout()
    }
  }
}
