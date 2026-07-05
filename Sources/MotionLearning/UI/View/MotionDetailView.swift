//
//  MotionDetailView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 31.03.23.
//

import Motion
import SwiftUI

#if os(iOS)
  import UIKit
#endif

struct MotionDetailView: View {
  @State var motion: Motion
  @State private var shareURLs: [URL] = []
  @State private var sharing = false
  @State private var deleting = false
  @State private var mode: PredictionMode
  var viewModel: MotionViewModel
  @Environment(\.dismiss) private var dismiss

  init(motion: Motion, viewModel: MotionViewModel) {
    _motion = State(initialValue: motion)
    self.viewModel = viewModel
    _mode = State(initialValue: viewModel.configuration.defaultMode)
  }

  var body: some View {
    VStack {
      VStack(alignment: .leading, spacing: 8) {
        TextField(
          "Title",
          text: Binding(
            get: { motion.title ?? "" },
            set: { motion.title = $0.isEmpty ? nil : $0 }
          )
        )
        #if os(iOS)
          .toolbar {
            ToolbarItem(placement: .keyboard) {
              Button("Done") {
                UIApplication.shared.sendAction(
                  #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
              }
            }
          }
        #endif
        HStack {
          if viewModel.predicting {
            ProgressView()
            Button("Cancel") {
              viewModel.cancelPrediction()
            }
          } else {
            Button(viewModel.configuration.predictButtonTitle) {
              Task {
                motion = await viewModel.predictMotion(motion, mode: mode)
              }
            }
          }
          Spacer()
          Picker(viewModel.configuration.predictionPickerTitle, selection: $mode) {
            ForEach(viewModel.configuration.predictionModes) { configuredMode in
              Text(configuredMode.title).tag(configuredMode)
            }
          }
          #if os(iOS)
            .pickerStyle(.segmented)
          #endif
        }

        HStack {
          Text(viewModel.configuration.allLabelsTitle)
          Spacer()
          Menu {
            ForEach(viewModel.configuration.labelOptions, id: \.value) { option in
              Button(option.displayName) {
                setAllLabels(option.storedLabel)
              }
            }
            Button("Clear", role: .destructive) {
              setAllLabels(nil)
            }
          } label: {
            Text(allLabelsDescription() ?? "—")
          }
        }

        Text("Timestamp: \(motion.timestamp.formatted(date: .numeric, time: .standard))").font(
          .footnote)
      }.padding()

      List {
        NavigationLink {
          MotionSessionChartView(motion: $motion, compact: false)
        } label: {
          MotionSessionChartView(motion: $motion, compact: true)
        }

        ForEach(motion.data.indices, id: \.self) { index in
          NavigationLink(destination: MotionDataView(motionData: motion.data[index])) {
            MotionWindowRow(
              window: $motion.data[index],
              configuration: viewModel.configuration)
          }
        }.onDelete(perform: delete)
      }
    }
    .toolbar {
      ToolbarItem {
        NavigationLink {
          MotionReviewView(motion: $motion, viewModel: viewModel)
        } label: {
          Image(systemName: "checklist")
        }
      }
      ToolbarItem {
        Button(action: {
          viewModel.saveMotion(motion)
          dismiss()
        }) {
          Image(systemName: "square.and.arrow.down")
        }
      }
      ToolbarItem {
        Button(action: {
          deleting = true
        }) {
          Image(systemName: "trash")
        }
      }
      ToolbarItem {
        Button(action: {
          Task {
            shareURLs = await viewModel.shareMotion(motion)
            sharing = !shareURLs.isEmpty
          }
        }) {
          Image(systemName: "square.and.arrow.up")
        }
      }
    }
    .sheet(isPresented: $sharing) {
      ShareView(activityItems: shareURLs, title: viewModel.configuration.shareTitle)
    }
    .alert(viewModel.configuration.ui.deleteAlertTitle, isPresented: $deleting) {
      Button("Delete", role: .destructive) {
        viewModel.deleteMotion(motion)
        dismiss()
      }
      Button("Cancel", role: .cancel) {
        deleting = false
      }
    } message: {
      Text(viewModel.configuration.ui.deleteAlertMessage)
    }
  }

  private func setAllLabels(_ storedLabel: String?) {
    for index in motion.data.indices {
      motion.data[index].label = storedLabel
      motion.data[index].labelSource = storedLabel == nil ? nil : .human
    }
  }

  private func allLabelsDescription() -> String? {
    let firstLabel = motion.data.first?.label
    guard motion.data.allSatisfy({ $0.label == firstLabel }) else { return "mixed" }
    guard let firstLabel else { return nil }
    if let displayName = viewModel.configuration.displayName(forStoredLabel: firstLabel) {
      return "\(firstLabel) (\(displayName))"
    }
    return firstLabel
  }

  private func delete(at offsets: IndexSet) {
    motion.data.remove(atOffsets: offsets)
  }
}

/// One window in the session list: label + provenance badge + quick label menu.
struct MotionWindowRow: View {
  @Binding var window: MotionData
  let configuration: MotionLearningConfiguration

  var body: some View {
    HStack(alignment: .center) {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 6) {
          if let label = window.label {
            Text(configuration.displayName(forStoredLabel: label) ?? label)
              .font(.footnote).bold()
          } else {
            Text("Unlabeled")
              .font(.footnote).bold()
              .foregroundStyle(.orange)
          }
          labelSourceBadge
        }
        Text(
          "\(window.timestamp.formatted(date: .omitted, time: .standard)) · \(window.device.capitalized)"
        )
        .font(.footnote)
        .foregroundStyle(.secondary)
      }
      Spacer()
      Menu {
        ForEach(configuration.labelOptions, id: \.value) { option in
          Button(option.displayName) {
            window.label = option.storedLabel
            window.labelSource = .human
          }
        }
        Button("Clear", role: .destructive) {
          window.label = nil
          window.labelSource = nil
        }
      } label: {
        Image(systemName: "tag")
      }
      .buttonStyle(.borderless)
    }
    .padding(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
  }

  @ViewBuilder
  private var labelSourceBadge: some View {
    switch window.labelSource {
    case .human:
      Image(systemName: "checkmark.seal.fill")
        .font(.caption2)
        .foregroundStyle(.green)
    case .predicted(_, let probability):
      Text("\(Int(probability * 100))%")
        .font(.caption2)
        .foregroundStyle(.secondary)
    case nil:
      EmptyView()
    }
  }
}

#Preview {
  let motion = Motion(id: UUID(), timestamp: Date())
  let viewModel = MotionViewModel()
  MotionDetailView(motion: motion, viewModel: viewModel)
}
