//
//  MotionReviewView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//
//  Active-learning review: windows that most need human eyes come first
//  (unlabeled, then predicted sorted by ascending confidence). One tap
//  confirms a prediction or assigns a label as human ground truth.
//

import Motion
import SwiftUI

struct MotionReviewView: View {
  @Binding var motion: Motion
  var viewModel: MotionViewModel
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    List {
      if reviewOrder.isEmpty {
        ContentUnavailableView(
          "All windows verified",
          systemImage: "checkmark.seal.fill")
      }
      ForEach(reviewOrder, id: \.self) { index in
        reviewRow(index: index)
      }
    }
    .navigationTitle(viewModel.configuration.ui.reviewTitle)
    .toolbar {
      ToolbarItem {
        Button(action: {
          viewModel.updateLabels(motion)
          dismiss()
        }) {
          Image(systemName: "square.and.arrow.down")
        }
      }
    }
  }

  /// Indices of windows needing review: unlabeled first, then unverified
  /// predictions ordered by ascending confidence.
  private var reviewOrder: [Int] {
    motion.data.indices
      .filter { motion.data[$0].labelSource?.isHuman != true }
      .sorted { lhs, rhs in
        priority(of: motion.data[lhs]) < priority(of: motion.data[rhs])
      }
  }

  private func priority(of window: MotionData) -> Double {
    if window.label == nil { return -1 }
    return window.labelSource?.probability ?? 0
  }

  @ViewBuilder
  private func reviewRow(index: Int) -> some View {
    let window = motion.data[index]
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          if let label = window.label {
            let name = viewModel.configuration.displayName(forStoredLabel: label) ?? label
            if let probability = window.labelSource?.probability {
              Text("\(name) · \(Int(probability * 100))%")
                .font(.footnote).bold()
            } else {
              Text(name).font(.footnote).bold()
            }
          } else {
            Text("Unlabeled").font(.footnote).bold().foregroundStyle(.orange)
          }
          Text(window.timestamp.formatted(date: .omitted, time: .standard))
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer()
        if window.label != nil {
          Button(viewModel.configuration.ui.acceptPredictionTitle) {
            motion.data[index].labelSource = .human
          }
          .buttonStyle(.borderedProminent)
          .controlSize(.small)
        }
      }

      // Quick label chips — one tap sets human ground truth.
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          ForEach(viewModel.configuration.labelOptions, id: \.value) { option in
            Button(option.displayName) {
              motion.data[index].label = option.storedLabel
              motion.data[index].labelSource = .human
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(window.label == option.storedLabel ? .accentColor : .secondary)
          }
        }
      }
    }
    .padding(.vertical, 4)
  }
}

#Preview {
  let unlabeled = MotionData(device: "phone", timestamp: Date(), data: [])
  let predicted = MotionData(
    label: "1",
    labelSource: .predicted(model: "Test", probability: 0.71),
    device: "phone",
    timestamp: Date().addingTimeInterval(1),
    data: [])
  let motion = Motion(id: UUID(), timestamp: Date(), data: [unlabeled, predicted])
  NavigationStack {
    MotionReviewView(
      motion: .constant(motion),
      viewModel: MotionViewModel())
  }
}
