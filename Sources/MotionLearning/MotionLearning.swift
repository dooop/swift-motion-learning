//
//  MotionLearning.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 28.02.26.
//

import SwiftUI

@MainActor
public struct MotionLearning: View {
  @StateObject private var viewModel = MotionViewModel()

  public init() {}

  public var body: some View {
    NavigationView {
      MotionRecordingView()
        .navigationTitle("Recording")
    }.tabItem {
      Image(systemName: "figure.skating")
      Text("Recording")
    }
    .environmentObject(viewModel)
  }
}

#Preview {
  MotionLearning()
}
