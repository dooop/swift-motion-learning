//
//  WorkoutRecordingView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.03.23.
//

import SwiftUI
import WatchConnectivity

struct WorkoutRecordingView: View {
  @ObservedObject var viewModel: WorkoutViewModel

  var body: some View {
    let recordingAction = viewModel.recording ? viewModel.stopWorkout : viewModel.startWorkout
    let recordingImage =
      viewModel.recording
      ? Image(systemName: "stop.circle.fill") : Image(systemName: "play.circle.fill")
    let connectivityImage =
      viewModel.connectivity ? Image(systemName: "iphone") : Image(systemName: "iphone.slash")

    VStack {
      Button(action: {
        recordingAction()
      }) {
        recordingImage
          .resizable()
      }.frame(width: 96, height: 96)

      Button(action: {
        viewModel.connectivity = !viewModel.connectivity
      }) {
        connectivityImage
          .resizable()
          .scaledToFit()
      }.frame(width: 42, height: 42)
    }.toolbar {
      if viewModel.motion != nil {
        ToolbarItem(placement: .confirmationAction) {
          NavigationLink(destination: WorkoutView(viewModel: viewModel)) {
            Image(systemName: "chart.xyaxis.line")
          }
        }
      }
    }
  }
}

#Preview {
  WorkoutRecordingView(viewModel: WorkoutViewModel())
}
