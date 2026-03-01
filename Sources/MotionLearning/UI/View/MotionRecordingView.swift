//
//  MotionRecordingView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import Motion
import SwiftUI

struct MotionRecordingView: View {
  @EnvironmentObject var viewModel: MotionViewModel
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
        viewModel.syncWatch
        ? Image(systemName: "applewatch") : Image(systemName: "applewatch.slash")

      Button(action: {
        recordingAction()
      }) {
        recordingImage
          .resizable()
          .scaledToFit()
          .frame(width: 100, height: 100)
      }

      HStack(spacing: 12) {
        if viewModel.connectivityAvailable {
          Button(action: {
            viewModel.syncWatch.toggle()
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
        .presentationDragIndicator(.visible)
      }
    )
    .toolbar {
      ToolbarItem(placement: .navigationBarLeading) {
        Button(action: {
          showHistory = true
        }) {
          Image(systemName: "clock")
        }
      }
      if viewModel.recording {
        ToolbarItem {
          ProgressView()
        }
      }
      if let motion = viewModel.currentRecording {
        ToolbarItem {
          Button(action: {
            viewModel.saveMotion(motion)
          }) {
            Image(systemName: "square.and.arrow.down")
          }
        }
        ToolbarItem {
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
