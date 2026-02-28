//
//  WorkoutView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 09.05.23.
//

import SwiftUI
import WatchConnectivity

struct WorkoutView: View {
  @ObservedObject var viewModel: WorkoutViewModel

  var body: some View {
    ZStack {
      VStack {
        Button("Send to iPhone") {
          viewModel.syncMotion()
        }
        .disabled(viewModel.syncing)
        .tint(.accentColor)

        Button("Delete", role: .destructive) {
          viewModel.deleteMotion()
        }
        .disabled(viewModel.syncing)
      }

      if viewModel.syncing {
        ProgressView()
      }
    }

  }
}

#Preview {
  WorkoutView(viewModel: WorkoutViewModel())
}
