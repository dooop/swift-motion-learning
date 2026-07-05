//
//  MotionHistoryView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 31.03.23.
//

import Motion
import SwiftUI

struct MotionHistoryView: View {
  @Environment(MotionViewModel.self) private var viewModel
  @State private var exportURLs: [URL] = []
  @State private var exporting = false
  @State private var preparingExport = false

  var body: some View {
    @Bindable var viewModel = viewModel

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
        Toggle(
          viewModel.configuration.ui.needsReviewFilterTitle,
          isOn: $viewModel.showOnlyNeedsReview)
      }.padding()

      List {
        ForEach(viewModel.filteredSummaries) { summary in
          NavigationLink(
            destination: MotionSessionLoaderView(sessionID: summary.id)
          ) {
            MotionSessionSummaryRow(summary: summary)
          }
        }.onDelete(perform: delete)
      }.onAppear(perform: viewModel.fetchSummaries)
    }
    .toolbar {
      ToolbarItem {
        if preparingExport {
          ProgressView()
        } else {
          Button(action: {
            preparingExport = true
            Task {
              exportURLs = await viewModel.exportSessions()
              preparingExport = false
              exporting = !exportURLs.isEmpty
            }
          }) {
            Label(viewModel.configuration.ui.exportTitle, systemImage: "square.and.arrow.up")
          }
        }
      }
    }
    .sheet(isPresented: $exporting) {
      ShareView(activityItems: exportURLs, title: viewModel.configuration.shareTitle)
    }
  }

  private func delete(at offsets: IndexSet) {
    offsets.map { viewModel.filteredSummaries[$0].id }.forEach(viewModel.deleteSession)
  }
}

/// One session in the history list: title, time, window count, label
/// distribution, and a review badge when windows are unlabeled/unverified.
struct MotionSessionSummaryRow: View {
  let summary: MotionSessionSummary

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text(summary.title ?? "Session")
        if summary.needsReview {
          Image(systemName: "exclamationmark.circle.fill")
            .font(.caption)
            .foregroundStyle(.orange)
        }
      }
      Text(
        "\(summary.timestamp.formatted(date: .numeric, time: .standard)) · \(summary.windowCount) windows"
      )
      .font(.footnote)
      .foregroundStyle(.secondary)
      if !summary.labelCounts.isEmpty || summary.unlabeledCount > 0 {
        Text(labelDistribution)
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
  }

  private var labelDistribution: String {
    var parts = summary.labelCounts
      .sorted(by: { $0.key < $1.key })
      .map { "\($0.key)×\($0.value)" }
    if summary.unlabeledCount > 0 {
      parts.append("unlabeled×\(summary.unlabeledCount)")
    }
    return parts.joined(separator: " · ")
  }
}

/// Loads the full session (with samples) only when the user actually opens it.
struct MotionSessionLoaderView: View {
  let sessionID: UUID
  @Environment(MotionViewModel.self) private var viewModel
  @State private var motion: Motion?

  var body: some View {
    Group {
      if let motion {
        MotionDetailView(motion: motion, viewModel: viewModel)
      } else {
        ProgressView()
          .task {
            motion = await viewModel.loadMotion(id: sessionID)
          }
      }
    }
  }
}

#Preview {
  MotionHistoryView()
    .environment(MotionViewModel())
}
