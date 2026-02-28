//
//  MotionRecordingView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import SwiftUI

struct MotionRecordingView: View {
  @EnvironmentObject var viewModel: MotionViewModel
  @StateObject var connectivityManager = WatchConnectivityManager.shared
  @State var syncWatch = false

  var body: some View {
    VStack(spacing: 24) {
      let recordingAction = viewModel.recording ? viewModel.stopRecording : viewModel.startRecording
      let recordingImage =
        viewModel.recording
        ? Image(systemName: "stop.circle.fill") : Image(systemName: "play.circle.fill")
      let soundImage =
        viewModel.soundOn ? Image(systemName: "speaker.wave.1") : Image(systemName: "speaker.slash")
      let syncImage =
        syncWatch ? Image(systemName: "applewatch") : Image(systemName: "applewatch.slash")

      Button(action: {
        if syncWatch, connectivityManager.available {
          connectivityManager.sendMessage([Connectivity.record.command: !viewModel.recording])
        }
        recordingAction()
      }) {
        recordingImage
          .resizable()
          .scaledToFit()
          .frame(width: 100, height: 100)
      }

      HStack(spacing: 12) {
        if connectivityManager.available {
          Button(action: {
            syncWatch = !syncWatch
          }) {
            syncImage
              .resizable()
              .scaledToFit()
              .frame(width: 50, height: 50)
          }
        }

        Button(action: {
          viewModel.turnSoundOn(!viewModel.soundOn)
        }) {
          soundImage
            .resizable()
            .scaledToFit()
            .frame(width: 50, height: 50)
        }
      }
    }
    .toolbar {
      if viewModel.recording {
        ToolbarItem(placement: .navigationBarTrailing) {
          ProgressView()
        }
      }
      if let motion = viewModel.currentRecording {
        ToolbarItem(placement: .navigationBarTrailing) {
          Button(action: {
            viewModel.saveMotion(motion)
          }) {
            Image(systemName: "square.and.arrow.down")
          }
        }
        ToolbarItem(placement: .navigationBarTrailing) {
          NavigationLink(
            destination: MotionView(
              motion: motion,
              viewModel: viewModel)
          ) {
            Image(systemName: "figure.skating")
          }
        }
      }

    }
  }
}

struct MotionRecordingView_Previews: PreviewProvider {
  static var previews: some View {
    MotionRecordingView()
      .environmentObject(MotionViewModel())
  }
}
