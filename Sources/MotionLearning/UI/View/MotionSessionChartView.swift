//  MotionSessionChartView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 10.08.25.
//

import Charts
import Motion
import SwiftUI

struct MotionSessionChartView: View {
  let motion: Motion
  let compact: Bool
  @EnvironmentObject private var viewModel: MotionViewModel
  @State private var detectedMarkers: [Date] = []
  @State private var draggingIndex: Int? = nil
  @State private var xDomain: ClosedRange<Date>? = nil
  @State private var lastMagnification: CGFloat = 1.0
  @State private var isPanningChart: Bool = false
  @State private var panStartDomain: ClosedRange<Date>? = nil

  var body: some View {
    if compact {
      chart
    } else {
      List {
        chart
          .chartOverlay { (proxy: ChartProxy) in
            if let plotFrame = proxy.plotFrame {
              GeometryReader { (geometry: GeometryProxy) in
                let frame: CGRect = geometry[plotFrame]
                ZStack {
                  ForEach(detectedMarkers.indices, id: \.self) { (index: Int) in
                    let date: Date = detectedMarkers[index]
                    if let xPos: CGFloat = proxy.position(forX: date) {
                      let handleWidth: CGFloat = 6
                      Rectangle()
                        .fill(
                          (draggingIndex == index)
                            ? Color.red.opacity(0.25) : Color.red.opacity(0.12)
                        )
                        .frame(width: handleWidth)
                        .position(x: frame.origin.x + xPos, y: frame.midY)
                        .gesture(
                          DragGesture(minimumDistance: 0)
                            .onChanged { (value: DragGesture.Value) in
                              if draggingIndex == nil { draggingIndex = index }
                              let localX: CGFloat = value.location.x - frame.origin.x
                              if let newDate: Date = proxy.value(atX: localX) {
                                let bounds = sessionBounds
                                let clamped: Date = max(bounds.start, min(newDate, bounds.end))
                                detectedMarkers[index] = clamped
                                detectedMarkers.sort()
                              }
                            }
                            .onEnded { _ in draggingIndex = nil }
                        )
                        .accessibilityLabel(
                          "\(viewModel.configuration.marker.markerAccessibilityTitle) \(index + 1)"
                        )
                        .accessibilityAddTraits(.isButton)
                    }
                  }
                }
                .contentShape(Rectangle())
                .gesture(
                  DragGesture(minimumDistance: 20)
                    .onChanged { (value: DragGesture.Value) in
                      guard draggingIndex == nil else { return }
                      let localStartX: CGFloat = value.startLocation.x - frame.origin.x
                      let localCurrentX: CGFloat = value.location.x - frame.origin.x
                      if isZoomed {
                        guard let startDate: Date = proxy.value(atX: localStartX),
                          let currentDate: Date = proxy.value(atX: localCurrentX)
                        else { return }
                        if !isPanningChart {
                          isPanningChart = true
                          panStartDomain = xDomain
                        }
                        guard let base = panStartDomain else { return }
                        let dt: TimeInterval = currentDate.timeIntervalSince(startDate)
                        var newLower: Date = base.lowerBound.addingTimeInterval(-dt)
                        var newUpper: Date = base.upperBound.addingTimeInterval(-dt)
                        let full = sessionBounds
                        let width = newUpper.timeIntervalSince(newLower)
                        if newLower < full.start {
                          newLower = full.start
                          newUpper = full.start.addingTimeInterval(width)
                        }
                        if newUpper > full.end {
                          newUpper = full.end
                          newLower = full.end.addingTimeInterval(-width)
                        }
                        withAnimation(.linear(duration: 0.01)) { xDomain = newLower...newUpper }
                      } else {
                        let localX: CGFloat = value.location.x - frame.origin.x
                        guard let date: Date = proxy.value(atX: localX) else { return }
                        if detectedMarkers.isEmpty {
                          detectedMarkers = [date]
                        } else {
                          let idx: Int = draggingIndex ?? nearestMarkerIndex(to: date)
                          draggingIndex = idx
                          let bounds = sessionBounds
                          let clamped: Date = max(bounds.start, min(date, bounds.end))
                          detectedMarkers[idx] = clamped
                          detectedMarkers.sort()
                        }
                      }
                    }
                    .onEnded { _ in
                      draggingIndex = nil
                      isPanningChart = false
                      panStartDomain = nil
                    }
                )
                .simultaneousGesture(
                  MagnificationGesture()
                    .onChanged { (value: CGFloat) in
                      guard let domain = xDomain else { return }
                      let scaleDelta: CGFloat = max(0.001, value / lastMagnification)
                      lastMagnification = value
                      let full = sessionBounds
                      let currentWidth: TimeInterval = domain.upperBound.timeIntervalSince(
                        domain.lowerBound)
                      var newWidth: TimeInterval = currentWidth / scaleDelta
                      newWidth = min(max(newWidth, 0.5), full.duration)
                      let mid: Date = domain.lowerBound.addingTimeInterval(currentWidth / 2)
                      var newLower: Date = mid.addingTimeInterval(-newWidth / 2)
                      var newUpper: Date = mid.addingTimeInterval(newWidth / 2)
                      if newLower < full.start {
                        let shift = full.start.timeIntervalSince(newLower)
                        newLower = newLower.addingTimeInterval(shift)
                        newUpper = newUpper.addingTimeInterval(shift)
                      }
                      if newUpper > full.end {
                        let shift = newUpper.timeIntervalSince(full.end)
                        newLower = newLower.addingTimeInterval(-shift)
                        newUpper = newUpper.addingTimeInterval(-shift)
                      }
                      withAnimation(.linear(duration: 0.01)) { xDomain = newLower...newUpper }
                    }
                    .onEnded { _ in lastMagnification = 1.0 }
                )
                .simultaneousGesture(
                  TapGesture(count: 2)
                    .onEnded {
                      withAnimation(.easeInOut(duration: 0.15)) {
                        xDomain = sessionBounds.start...sessionBounds.end
                      }
                    }
                )
              }
            }
          }

        Section(viewModel.configuration.marker.sectionTitle) {
          if detectedMarkers.isEmpty {
            Text(viewModel.configuration.marker.emptyStateText)
              .font(.footnote)
              .foregroundColor(.secondary)
          } else {
            ForEach(detectedMarkers.indices, id: \.self) { i in
              HStack {
                Text("\(viewModel.configuration.marker.markerListItemTitle) \(i + 1)")
                Spacer()
                Text(detectedMarkers[i].formatted(date: .omitted, time: .standard))
                  .foregroundColor(.secondary)
              }
            }
            .onDelete { idx in detectedMarkers.remove(atOffsets: idx) }
          }

          let startEnd = sessionBounds
          Button("Add", systemImage: "plus") {
            let mid = startEnd.start.addingTimeInterval(startEnd.duration / 2)
            detectedMarkers.append(mid)
            detectedMarkers.sort()
          }
        }

        Button(viewModel.configuration.marker.saveCopyTitle, systemImage: "square.and.arrow.down") {
          let sanitized = relabelWindows(by: detectedMarkers)
          let copy = Motion(
            id: UUID(),
            timestamp: motion.timestamp,
            title: "\(motion.title ?? "Untitled") - \(viewModel.configuration.copiedSessionSuffix)",
            data: sanitized)
          viewModel.saveMotion(copy)
        }.hidden()  // TODO: fix save copy button
      }
    }
  }

  var chart: some View {
    Chart {
      ForEach(markerWindows, id: \.self) { (range: ClosedRange<Date>) in
        RectangleMark(
          xStart: .value("Window Start", range.lowerBound as Date),
          xEnd: .value("Window End", range.upperBound as Date),
          yStart: .value("Min", yDomain.lowerBound as Double),
          yEnd: .value("Max", yDomain.upperBound as Double)
        )
        .foregroundStyle(Color.red.opacity(0.08))
      }

      ForEach(seriesPoints, id: \.id) { (p: SeriesPoint) in
        LineMark(
          x: .value("Time", p.date as Date),
          y: .value("Acceleration", p.value as Double)
        )
        .foregroundStyle(by: .value("Axis", p.axis.rawValue))
        .interpolationMethod(.linear)
      }

      ForEach(windowBoundaries, id: \.self) { (date: Date) in
        RuleMark(x: .value("Window", date))
          .foregroundStyle(Color.gray.opacity(0.15))
      }

      ForEach(detectedMarkers, id: \.self) { (date: Date) in
        RuleMark(x: .value(viewModel.configuration.marker.markerTitle, date))
          .lineStyle(StrokeStyle(lineWidth: 2, dash: [6]))
          .foregroundStyle(.red)
          .annotation(position: .top, alignment: .center) {
            Text(viewModel.configuration.marker.markerTitle)
              .font(.caption2)
              .padding(2)
              .background(Color.red.opacity(0.1))
              .clipShape(RoundedRectangle(cornerRadius: 4))
          }
      }
    }
    .chartXAxisLabel("Time")
    .chartYAxisLabel("Acceleration")
    .chartXScale(domain: (xDomain ?? (sessionBounds.start...sessionBounds.end)))
    .chartYScale(domain: yDomain)
    .chartLegend(position: .automatic)
    .onAppear {
      if detectedMarkers.isEmpty { detectedMarkers = initialMarkersFromLabels() }
      if xDomain == nil { xDomain = sessionBounds.start...sessionBounds.end }
    }
  }
}

#Preview {
  let sensor = (0..<50).map { i in
    MotionSensorData(
      id: UUID(), timestamp: Double(i) * 0.02, accelerationX: sin(Double(i) / 3.0),
      accelerationY: 0.1, accelerationZ: 0.2, rotationX: 0.01, rotationY: 0.02, rotationZ: 0.03)
  }
  let md = MotionData(label: "1", device: Device.current.name, timestamp: Date(), data: sensor)
  let motion = Motion(id: UUID(), timestamp: Date(), title: "Session", data: [md])
  NavigationView { MotionSessionChartView(motion: motion, compact: false) }
    .environmentObject(MotionViewModel())
}

// MARK: - Helpers

extension MotionSessionChartView {
  fileprivate var windowSeconds: Double {
    viewModel.configuration.recording.windowDuration
  }

  fileprivate struct Sample: Hashable, Identifiable {
    let id = UUID()
    let date: Date
    let ax: Double
    let ay: Double
    let az: Double
  }

  fileprivate enum AxisSeries: String, CaseIterable {
    case x = "X"
    case y = "Y"
    case z = "Z"
  }

  fileprivate struct SeriesPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
    let axis: AxisSeries
  }

  fileprivate var samples: [Sample] {
    var all: [Sample] = []
    for window in motion.data {
      let normalized = window.formatTimestamps()
      let windowStart = window.timestamp
      for s in normalized {
        let date = windowStart.addingTimeInterval(s.timestamp)
        all.append(
          Sample(date: date, ax: s.accelerationX, ay: s.accelerationY, az: s.accelerationZ))
      }
    }
    return all.sorted(by: { $0.date < $1.date })
  }

  fileprivate var yDomain: ClosedRange<Double> {
    let ys = samples.flatMap { [$0.ax, $0.ay, $0.az] }
    guard let minY = ys.min(), let maxY = ys.max() else { return -1...1 }
    let pad = max(0.1, (maxY - minY) * 0.1)
    return (minY - pad)...(maxY + pad)
  }

  fileprivate var sessionBounds: (start: Date, end: Date, duration: TimeInterval) {
    let start = motion.data.map { $0.timestamp }.min() ?? motion.timestamp
    let end = motion.data.map { $0.timestamp.addingTimeInterval(windowSeconds) }.max() ?? start
    return (start, end, end.timeIntervalSince(start))
  }

  fileprivate var isZoomed: Bool {
    guard let domain = xDomain else { return false }
    return domain.upperBound.timeIntervalSince(domain.lowerBound) < sessionBounds.duration - 0.25
  }

  fileprivate var windowBoundaries: [Date] {
    var dates = motion.data.map { $0.timestamp }.sorted()
    if let last = dates.last { dates.append(last.addingTimeInterval(windowSeconds)) }
    return dates
  }

  fileprivate var seriesPoints: [SeriesPoint] {
    var pts: [SeriesPoint] = []
    for s in samples {
      pts.append(SeriesPoint(date: s.date, value: s.ax, axis: .x))
      pts.append(SeriesPoint(date: s.date, value: s.ay, axis: .y))
      pts.append(SeriesPoint(date: s.date, value: s.az, axis: .z))
    }
    return pts
  }

  fileprivate func nearestMarkerIndex(to date: Date) -> Int {
    guard !detectedMarkers.isEmpty else { return 0 }
    var best = 0
    var bestDelta = TimeInterval.greatestFiniteMagnitude
    for (i, d) in detectedMarkers.enumerated() {
      let delta = abs(d.timeIntervalSince(date))
      if delta < bestDelta {
        bestDelta = delta
        best = i
      }
    }
    return best
  }

  fileprivate func initialMarkersFromLabels() -> [Date] {
    var markers: [Date] = []
    for window in motion.data {
      let count = viewModel.configuration.markerCount(forStoredLabel: window.label)
      guard count > 0 else { continue }
      let start = window.timestamp
      let spacing = windowSeconds / Double(count + 1)
      for index in 1...count {
        markers.append(start.addingTimeInterval(spacing * Double(index)))
      }
    }
    return markers.sorted()
  }

  fileprivate func relabelWindows(by markers: [Date]) -> [MotionData] {
    let bounds = sessionBounds
    let clamped = markers.filter { $0 >= bounds.start && $0 <= bounds.end }.sorted()
    var labeled = motion.data
    for (i, window) in labeled.enumerated() {
      let start = window.timestamp
      let end = start.addingTimeInterval(windowSeconds)
      let count = clamped.filter { $0 >= start && $0 < end }.count
      labeled[i].label = viewModel.configuration.storedLabel(forMarkerCount: count)
    }
    return labeled
  }

  fileprivate func windowRange(containing date: Date) -> ClosedRange<Date>? {
    for window in motion.data {
      let start = window.timestamp
      let end = start.addingTimeInterval(windowSeconds)
      if date >= start && date < end { return start...end }
    }
    return nil
  }

  fileprivate var markerWindows: [ClosedRange<Date>] {
    let bounds = sessionBounds
    return
      detectedMarkers
      .filter { $0 >= bounds.start && $0 <= bounds.end }
      .compactMap { windowRange(containing: $0) }
  }
}
