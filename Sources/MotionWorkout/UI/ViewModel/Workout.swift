//
//  Workout.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 09.05.23.
//

import CoreMotion
import HealthKit
import MotionRecorder

class Workout: ObservableObject {

  private let configuration: MotionWorkoutConfiguration

  private var session: HKWorkoutSession?
  private var builder: HKLiveWorkoutBuilder?

  private lazy var healthStore: HKHealthStore = {
    return HKHealthStore()
  }()

  private lazy var motionRecorder: MotionRecorder = {
    let recorder = MotionRecorder(self)
    recorder.$recording.assign(to: &$recording)
    return recorder
  }()

  @Published var motion: Motion?
  @Published private(set) var recording: Bool = false

  init(configuration: MotionWorkoutConfiguration = MotionWorkoutConfiguration()) {
    self.configuration = configuration
  }

  func start() {
    if session != nil {
      return
    }

    let workoutConfiguration = HKWorkoutConfiguration()
    workoutConfiguration.activityType = configuration.activityType
    workoutConfiguration.locationType = configuration.locationType

    do {
      session = try HKWorkoutSession(healthStore: healthStore, configuration: workoutConfiguration)
    } catch {
      fatalError("Unable to create the workout session!")
    }

    builder = session?.associatedWorkoutBuilder()
    builder?.dataSource = HKLiveWorkoutDataSource(
      healthStore: healthStore,
      workoutConfiguration: workoutConfiguration)

    let start = Date()
    motion = Motion(id: UUID(), timestamp: start)
    motionRecorder.start()
    session?.startActivity(with: start)
    builder?.beginCollection(
      withStart: start,
      completion: { success, _ in
        print("begin live workout \(success)")
      })
  }

  func stop() {
    if session == nil {
      return
    }

    motionRecorder.stop()
    let end = Date()
    session?.stopActivity(with: end)
    builder?.endCollection(
      withEnd: end,
      completion: { success, _ in
        print("end live workout \(success)")
      })

    session = nil
  }
}

extension Workout: MotionRecorderDelegate {
  func motionDataRecorded(_ data: [CMDeviceMotion]) {
    let sensorData = data.map({
      MotionSensorData(
        id: UUID(),
        timestamp: $0.timestamp,
        accelerationX: $0.userAcceleration.x,
        accelerationY: $0.userAcceleration.y,
        accelerationZ: $0.userAcceleration.z,
        rotationX: $0.rotationRate.x,
        rotationY: $0.rotationRate.y,
        rotationZ: $0.rotationRate.z)
    })
    let motionData = MotionData(
      label: nil,
      device: Device.current.name,
      timestamp: Date(),
      data: sensorData)
    self.motion?.data.append(motionData)
  }
}
