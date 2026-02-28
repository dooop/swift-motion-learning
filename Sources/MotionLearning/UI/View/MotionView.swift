//
//  MotionView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 31.03.23.
//

import MotionRecorder
import SwiftUI

struct MotionView: View {
  @State var motion: Motion
  @State private var sharing = false
  @State private var deleting = false
  @State private var filterWatch = false
  @State private var filterPhone = false
  @State private var mode: Prediction.Mode = .skate
  @ObservedObject var viewModel: MotionViewModel
  @Environment(\.presentationMode) var presentationMode: Binding<PresentationMode>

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
        .toolbar {
          ToolbarItem(placement: .keyboard) {
            Button("Done") {
              UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
          }
        }
        HStack {
          Button("Predict") {
            motion = viewModel.predictMotion(motion, mode: mode)
          }
          Spacer()
          Picker("Prediction", selection: $mode) {
            Text("Skating").tag(Prediction.Mode.skate)
            Text("Pushes").tag(Prediction.Mode.push)
          }
          #if os(iOS)
            .pickerStyle(.segmented)
          #endif
        }
        let firstLabel = motion.data.first?.label
        let allFirstLabel = motion.data.allSatisfy({ $0.label == firstLabel })
        var labels: String? =
          allFirstLabel
          ? "\(firstLabel ?? "") (\(firstLabel?.motionDescription ?? "unknown"))" : nil

        Stepper(
          "All Labels \(labels ?? "different")",
          value: Binding(
            get: {
              let pushes = try? Int.init(labels ?? "", format: .number)
              return pushes ?? -1
            },
            set: { newValue in
              labels = String(newValue)
              for (index, _) in motion.data.enumerated() {
                motion.data[index].label = labels
              }
            }
          ), in: -1...2)
        //                Toggle(isOn: $filterPhone) {
        //                    Text("Filter Phone")
        //                }
        //                Toggle(isOn: $filterWatch) {
        //                    Text("Filter Watch")
        //                }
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
                if let label, let description = label.motionDescription {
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
                    let pushes = try? Int.init(label ?? "", format: .number)
                    return pushes ?? -1
                  },
                  set: { newValue in
                    motion.data[index].label = String(newValue)
                  }
                ), in: -1...2)
            }.padding(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
          }
        }.onDelete(perform: delete)
      }
    }
    .toolbar {
      ToolbarItem(placement: .navigationBarTrailing) {
        Button(action: {
          viewModel.saveMotion(motion)
          presentationMode.wrappedValue.dismiss()
        }) {
          Image(systemName: "square.and.arrow.down")
        }
      }
      ToolbarItem(placement: .navigationBarTrailing) {
        Button(action: {
          deleting = true
        }) {
          Image(systemName: "trash")
        }
      }
      ToolbarItem(placement: .navigationBarTrailing) {
        Button(action: {
          sharing = true
        }) {
          Image(systemName: "square.and.arrow.up")
        }
      }
    }
    #if os(iOS)
      .sheet(isPresented: $sharing) {
        let urls = viewModel.shareMotion(motion)
        ShareView(activityItems: urls, title: "Share motion")
      }
    #endif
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

  private func delete(at offsets: IndexSet) {
    motion.data.remove(atOffsets: offsets)
  }
}

#Preview {
  let motion = Motion(id: UUID(), timestamp: Date())
  let viewModel = MotionViewModel()
  MotionView(motion: motion, viewModel: viewModel)
}
