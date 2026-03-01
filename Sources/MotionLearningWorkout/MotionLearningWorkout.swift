//
//  MotionLearningWorkout.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 28.02.26.
//

import Motion
import SwiftUI

#if os(iOS) || os(watchOS)
  import HealthKit

  public struct MotionLearningWorkoutConfiguration {
    public let activityType: HKWorkoutActivityType
    public let locationType: HKWorkoutSessionLocationType
    public let recorder: MotionRecorderConfiguration
    public let syncPhoneByDefault: Bool

    public init(
      activityType: HKWorkoutActivityType = .other,
      locationType: HKWorkoutSessionLocationType = .outdoor,
      recorder: MotionRecorderConfiguration = MotionRecorderConfiguration(),
      syncPhoneByDefault: Bool = false
    ) {
      self.activityType = activityType
      self.locationType = locationType
      self.recorder = recorder
      self.syncPhoneByDefault = syncPhoneByDefault
    }
  }

  public struct MotionLearningWorkout: View {
    @StateObject private var viewModel: WorkoutViewModel

    public init(
      configuration: MotionLearningWorkoutConfiguration = MotionLearningWorkoutConfiguration()
    ) {
      _viewModel = StateObject(wrappedValue: WorkoutViewModel(configuration: configuration))
    }

    public var body: some View {
      NavigationStack {
        WorkoutRecordingView(viewModel: viewModel)
      }
    }
  }

  #Preview {
    MotionLearningWorkout()
  }
#else
  public struct MotionLearningWorkoutConfiguration {
    public let recorder: MotionRecorderConfiguration
    public let syncPhoneByDefault: Bool

    public init(
      recorder: MotionRecorderConfiguration = MotionRecorderConfiguration(),
      syncPhoneByDefault: Bool = false
    ) {
      self.recorder = recorder
      self.syncPhoneByDefault = syncPhoneByDefault
    }
  }

  public struct MotionLearningWorkout: View {
    public init(
      configuration: MotionLearningWorkoutConfiguration = MotionLearningWorkoutConfiguration()
    ) {
    }

    public var body: some View {
      Text("HealthKit is unavailable on this platform.")
    }
  }
#endif
