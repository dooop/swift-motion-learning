//
//  MotionHistoryView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 31.03.23.
//

import SwiftUI

struct MotionHistoryView: View {
  @EnvironmentObject var viewModel: MotionViewModel

  var body: some View {
    VStack {
      VStack {
        DatePicker(
          "From",
          selection: $viewModel.motionsStart,
          displayedComponents: [.date, .hourAndMinute])
        DatePicker(
          "To",
          selection: $viewModel.motionsEnd,
          displayedComponents: [.date, .hourAndMinute])
      }.padding()

      List {
        ForEach(viewModel.motions) { motion in
          NavigationLink(
            destination: MotionView(
              motion: motion,
              viewModel: viewModel)
          ) {
            VStack(alignment: .listRowSeparatorLeading, spacing: 4) {
              let motionTitle = motion.data.count == 1 ? "Motion" : "Motions"
              Text("\(motion.title ?? " ")")
              Text(
                "\(motion.timestamp.formatted(date: .numeric, time: .standard)) - \(motion.data.count) \(motionTitle)"
              )
              .font(.footnote)
            }
          }
        }.onDelete(perform: delete)
      }.onAppear(perform: viewModel.fetchMotions)
    }
  }

  private func delete(at offsets: IndexSet) {
    offsets.map { viewModel.motions[$0] }.forEach(viewModel.deleteMotion)
    viewModel.fetchMotions()
  }
}

struct MotionHistoryView_Previews: PreviewProvider {
  static var previews: some View {
    MotionHistoryView()
      .environmentObject(MotionViewModel())
  }
}
