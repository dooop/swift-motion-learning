//
//  MotionLearning.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 28.02.26.
//

import SwiftUI

@MainActor
public struct MotionLearning: View {
  @StateObject private var viewModel: MotionViewModel

  public init(configuration: MotionLearningConfiguration = MotionLearningConfiguration()) {
    _viewModel = StateObject(wrappedValue: MotionViewModel(configuration: configuration))
  }

  public var body: some View {
    NavigationStack {
      MotionRecordingView()
        .navigationTitle(viewModel.configuration.screenTitle)
    }
    .tabItem {
      Image(systemName: viewModel.configuration.tabSystemImage)
      Text(viewModel.configuration.tabTitle)
    }
    .environmentObject(viewModel)
  }
}

#Preview {
  MotionLearning()
}
