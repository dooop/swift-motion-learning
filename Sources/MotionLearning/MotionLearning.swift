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
    TabView {
      NavigationView {
        MotionRecordingView()
          .navigationTitle("Recording")
      }.tabItem {
        Image(systemName: "figure.skating")
        Text("Recording")
      }

      NavigationView {
        MotionHistoryView()
          .navigationTitle("History")
      }.tabItem {
        Image(systemName: "clock")
        Text("History")
      }
    }
    .environmentObject(viewModel)
    .tint(.accentColor)
  }
}

#Preview {
    MotionLearning()
}
