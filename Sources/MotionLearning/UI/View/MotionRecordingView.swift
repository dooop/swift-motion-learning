//
//  MotionRecordingView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import MotionRecorder
import SwiftUI

struct MotionRecordingView: View {
  @EnvironmentObject var viewModel: MotionViewModel
  @StateObject var connectivityManager = WatchConnectivityService.shared
  @State var syncWatch = false
  @State var showHistory = false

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
    .sheet(
      isPresented: $showHistory,
      content: {
        NavigationView {
          MotionHistoryView()
            .navigationTitle(viewModel.configuration.historyTitle)
        }
      }
    )
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        Button(action: {
          showHistory = true
        }) {
          Image(systemName: "clock")
        }
      }
      if viewModel.recording {
        ToolbarItem(placement: .topBarTrailing) {
          ProgressView()
        }
      }
      if let motion = viewModel.currentRecording {
        ToolbarItem(placement: .topBarTrailing) {
          Button(action: {
            viewModel.saveMotion(motion)
          }) {
            Image(systemName: "square.and.arrow.down")
          }
        }
        ToolbarItem(placement: .topBarTrailing) {
          NavigationLink(
            destination: MotionView(
              motion: motion,
              viewModel: viewModel)
          ) {
            Image(systemName: "chart.xyaxis.line")
          }
        }
      }

    }
  }
}

#Preview {
  NavigationView {
    MotionRecordingView()
      .environmentObject(MotionViewModel())
  }
}
