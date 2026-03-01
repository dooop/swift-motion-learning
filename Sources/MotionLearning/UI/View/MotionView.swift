//
//  MotionView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 31.03.23.
//

import Motion
import SwiftUI

#if os(iOS)
  import UIKit
#endif

struct MotionView: View {
  @State var motion: Motion
  @State private var sharing = false
  @State private var deleting = false
  @State private var filterWatch = false
  @State private var filterPhone = false
  @State private var mode: PredictionMode
  @ObservedObject var viewModel: MotionViewModel
  @Environment(\.presentationMode) var presentationMode: Binding<PresentationMode>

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
          Button(viewModel.configuration.predictButtonTitle) {
            Task {
              motion = await viewModel.predictMotion(motion, mode: mode)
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
        let firstLabel = motion.data.first?.label
        let allFirstLabel = motion.data.allSatisfy({ $0.label == firstLabel })
        var labels = allFirstLabel ? firstLabel : nil

        Stepper(
          "\(viewModel.configuration.allLabelsTitle) \(allLabelsDescription(for: labels) ?? "different")",
          value: Binding(
            get: {
              viewModel.configuration.value(forStoredLabel: labels)
            },
            set: { newValue in
              labels = viewModel.configuration.storedLabel(forValue: newValue)
              for (index, _) in motion.data.enumerated() {
                motion.data[index].label = labels
              }
            }
          ), in: viewModel.configuration.labelValueRange)

        Text("Timestamp: \(motion.timestamp.formatted(date: .numeric, time: .standard))").font(
          .footnote)
        Text("ID: \(motion.id)").font(.footnote)
      }.padding()

      List {
        NavigationLink {
          MotionSessionChartView(motion: motion, compact: false)
        } label: {
          MotionSessionChartView(motion: motion, compact: true)
        }

        ForEach(motion.data.indices, id: \.self) { index in
          NavigationLink(destination: MotionDataView(motionData: motion.data[index])) {
            HStack(alignment: .center) {
              let label = motion.data[index].label
              VStack(alignment: .leading) {
                if let label,
                  let description = viewModel.configuration.displayName(forStoredLabel: label)
                {
                  Text("Label: \(label) (\(description))").font(.footnote).bold()
                } else {
                  Text("Label:").font(.footnote).bold()
                }
                Text(
                  "Timestamp: \(motion.data[index].timestamp.formatted(date: .omitted, time: .standard))"
                ).font(.footnote)
                Text("Device: \(motion.data[index].device.capitalized)").font(.footnote)
              }
              Stepper(
                "",
                value: Binding(
                  get: {
                    viewModel.configuration.value(forStoredLabel: label)
                  },
                  set: { newValue in
                    motion.data[index].label = viewModel.configuration.storedLabel(
                      forValue: newValue)
                  }
                ), in: viewModel.configuration.labelValueRange)
            }.padding(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
          }
        }.onDelete(perform: delete)
      }
    }
    .toolbar {
      ToolbarItem {
        Button(action: {
          viewModel.saveMotion(motion)
          presentationMode.wrappedValue.dismiss()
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
          sharing = true
        }) {
          Image(systemName: "square.and.arrow.up")
        }
      }
    }
    .sheet(isPresented: $sharing) {
      let urls = viewModel.shareMotion(motion)
      ShareView(activityItems: urls, title: viewModel.configuration.shareTitle)
    }
    .alert(isPresented: $deleting) {
      Alert(
        title: Text("Delete Recording"),
        message: Text("Do you want to delete this recording permanently?"),
        primaryButton: .destructive(
          Text("Delete"),
          action: {
            viewModel.deleteMotion(motion)
            presentationMode.wrappedValue.dismiss()
          }),
        secondaryButton: .cancel(
          Text("Cancel"),
          action: {
            deleting = false
          })
      )
    }
  }

  private func allLabelsDescription(for storedLabel: String?) -> String? {
    guard let storedLabel else { return nil }
    if let displayName = viewModel.configuration.displayName(forStoredLabel: storedLabel) {
      return "\(storedLabel) (\(displayName))"
    }
    return storedLabel
  }

  private func delete(at offsets: IndexSet) {
    motion.data.remove(atOffsets: offsets)
  }
}

#Preview {
  let motion = Motion(id: UUID(), timestamp: Date())
  let viewModel = MotionViewModel()
  MotionView(motion: motion, viewModel: viewModel)
}
