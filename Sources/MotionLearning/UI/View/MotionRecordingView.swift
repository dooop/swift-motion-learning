//
//  MotionRecordingView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 30.03.23.
//

import Motion
import SwiftUI

#if os(iOS)
  import UIKit
#endif

struct MotionRecordingView: View {
  @Environment(MotionViewModel.self) private var viewModel
  @State var showHistory = false

  var body: some View {
    @Bindable var viewModel = viewModel

    VStack(spacing: 24) {
      if let warning = viewModel.storageWarning {
        Label(warning, systemImage: "exclamationmark.triangle.fill")
          .font(.footnote)
          .foregroundStyle(.orange)
          .padding(8)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
          .padding(.horizontal)
      }

      Spacer()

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

      if viewModel.recording, let start = viewModel.recordingStart {
        VStack(spacing: 4) {
          Text(start, style: .timer)
            .font(.system(.title2, design: .monospaced))
          if let motion = viewModel.currentRecording {
            Text("\(motion.data.count) windows · \(motion.markers.count) markers")
              .font(.footnote)
              .foregroundStyle(.secondary)
          }
        }
      }

      if viewModel.recording {
        Button(action: {
          viewModel.markEvent()
          playMarkerHaptic()
        }) {
          Label(viewModel.configuration.ui.eventButtonTitle, systemImage: "bolt.circle.fill")
            .font(.title3.bold())
            .padding(.vertical, 12)
            .padding(.horizontal, 24)
        }
        .buttonStyle(.borderedProminent)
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

      Spacer()
    }
    .alert(
      "Error",
      isPresented: Binding(
        get: { viewModel.errorMessage != nil },
        set: { if !$0 { viewModel.errorMessage = nil } }
      )
    ) {
      Button("OK", role: .cancel) { viewModel.errorMessage = nil }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
    .sheet(
      isPresented: $showHistory,
      content: {
        NavigationStack {
          MotionHistoryView()
            .navigationTitle(viewModel.configuration.historyTitle)
        }
        .presentationDragIndicator(.visible)
      }
    )
    .toolbar {
      ToolbarItem(placement: .navigation) {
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
          NavigationLink(
            destination: MotionDetailView(
              motion: motion,
              viewModel: viewModel)
          ) {
            Image(systemName: "chart.xyaxis.line")
          }
        }
      }
    }
  }

  private func playMarkerHaptic() {
    #if os(iOS)
      UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    #endif
  }
}

#Preview {
  NavigationStack {
    MotionRecordingView()
  }
  .environment(MotionViewModel())
}
