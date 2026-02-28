//
//  MotionWorkout.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 28.02.26.
//

import SwiftUI

public struct MotionWorkout: View {
  @StateObject private var viewModel = WorkoutViewModel()

  public init() {}

  public var body: some View {
    NavigationView {
      WorkoutRecordingView(viewModel: viewModel)
    }
  }
}

#Preview {
  MotionWorkout()
}
