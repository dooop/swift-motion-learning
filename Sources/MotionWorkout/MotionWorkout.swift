//
//  MotionWorkout.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 28.02.26.
//

import HealthKit
import SwiftUI

public struct MotionWorkoutConfiguration {
  public let activityType: HKWorkoutActivityType
  public let locationType: HKWorkoutSessionLocationType

  public init(
    activityType: HKWorkoutActivityType = .other,
    locationType: HKWorkoutSessionLocationType = .outdoor
  ) {
    self.activityType = activityType
    self.locationType = locationType
  }
}

public struct MotionWorkout: View {
  @StateObject private var viewModel: WorkoutViewModel

  public init(configuration: MotionWorkoutConfiguration = MotionWorkoutConfiguration()) {
    _viewModel = StateObject(wrappedValue: WorkoutViewModel(configuration: configuration))
  }

  public var body: some View {
    NavigationView {
      WorkoutRecordingView(viewModel: viewModel)
    }
  }
}

#Preview {
  MotionWorkout()
}
