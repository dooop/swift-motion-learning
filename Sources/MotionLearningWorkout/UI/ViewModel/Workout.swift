//
//  Workout.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 09.05.23.
//

#if os(iOS) || os(watchOS)
  import HealthKit
  import Motion

  @MainActor
  final class Workout: ObservableObject {
    private let configuration: MotionLearningWorkoutConfiguration

    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private let healthStore = HKHealthStore()
    private let motionRecorder: MotionRecordingService
    private var recordingTask: Task<Void, Never>?

    @Published var motion: Motion?
    @Published private(set) var recording = false

    init(configuration: MotionLearningWorkoutConfiguration = MotionLearningWorkoutConfiguration()) {
      self.configuration = configuration
      self.motionRecorder = MotionRecordingService(configuration: configuration.recorder)
    }

    func start() {
      guard session == nil else { return }

      let workoutConfiguration = HKWorkoutConfiguration()
      workoutConfiguration.activityType = configuration.activityType
      workoutConfiguration.locationType = configuration.locationType

      do {
        session = try HKWorkoutSession(
          healthStore: healthStore, configuration: workoutConfiguration)
      } catch {
        session = nil
        return
      }

      builder = session?.associatedWorkoutBuilder()
      builder?.dataSource = HKLiveWorkoutDataSource(
        healthStore: healthStore,
        workoutConfiguration: workoutConfiguration)

      let start = Date()
      motion = Motion(id: UUID(), timestamp: start)
      session?.startActivity(with: start)
      builder?.beginCollection(withStart: start) { _, _ in
      }

      recording = true
      recordingTask?.cancel()
      recordingTask = Task { [weak self] in
        guard let self else { return }

        let stream = await motionRecorder.updates()
        await motionRecorder.start()
        for await chunk in stream {
          if Task.isCancelled { break }
          await append(chunk: chunk)
        }
      }
    }

    func stop() {
      guard session != nil else { return }

      recordingTask?.cancel()
      recordingTask = nil
      Task {
        await motionRecorder.stop()
      }
      recording = false

      let end = Date()
      session?.stopActivity(with: end)
      builder?.endCollection(withEnd: end) { _, _ in
      }
      builder?.finishWorkout(completion: { _, _ in
      })
      session?.end()

      builder = nil
      session = nil
    }

    private func append(chunk: MotionChunk) async {
      let motionData = MotionData(
        label: nil,
        device: Device.current.name,
        timestamp: chunk.timestamp,
        data: chunk.samples)
      motion?.data.append(motionData)
    }
  }
#else
  import Foundation
  import Motion

  @MainActor
  final class Workout: ObservableObject {
    @Published var motion: Motion?
    @Published private(set) var recording = false

    init(configuration: MotionLearningWorkoutConfiguration = MotionLearningWorkoutConfiguration()) {
    }

    func start() {
      recording = false
    }

    func stop() {
      recording = false
    }
  }
#endif
