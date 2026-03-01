//
//  MotionLearningConfiguration.swift
//  swift-motion-learning
//
//  Created by Codex on 28.02.26.
//

import Foundation

public struct PredictionMode: Hashable, Sendable, Identifiable {
  public let id: String
  public let title: String

  public init(id: String, title: String) {
    self.id = id
    self.title = title
  }
}

public struct MotionLabelOption: Hashable, Sendable {
  public let value: Int
  public let storedLabel: String
  public let displayName: String

  public init(value: Int, storedLabel: String, displayName: String) {
    self.value = value
    self.storedLabel = storedLabel
    self.displayName = displayName
  }
}

public struct MotionLearningConfiguration {
  public struct Classifier {
    public let probabilityThreshold: Double
    public let modelResourceNameByModeID: [String: String]
    public let modelBundle: Bundle

    public init(
      probabilityThreshold: Double = 0.7,
      modelResourceNameByModeID: [String: String],
      modelBundle: Bundle? = nil
    ) {
      self.probabilityThreshold = probabilityThreshold
      self.modelResourceNameByModeID = modelResourceNameByModeID
      self.modelBundle = modelBundle ?? .module
    }

    public static func defaultValue() -> Self {
      Self(modelResourceNameByModeID: [:])
    }
  }

  public struct Marker {
    public let sectionTitle: String
    public let emptyStateText: String
    public let markerTitle: String
    public let markerListItemTitle: String
    public let markerAccessibilityTitle: String
    public let saveCopyTitle: String

    public init(
      sectionTitle: String = "Detected markers",
      emptyStateText: String = "No markers. Drag in the chart to add or move markers.",
      markerTitle: String = "Marker",
      markerListItemTitle: String = "Marker",
      markerAccessibilityTitle: String = "Marker",
      saveCopyTitle: String = "Save copy"
    ) {
      self.sectionTitle = sectionTitle
      self.emptyStateText = emptyStateText
      self.markerTitle = markerTitle
      self.markerListItemTitle = markerListItemTitle
      self.markerAccessibilityTitle = markerAccessibilityTitle
      self.saveCopyTitle = saveCopyTitle
    }
  }

  public let screenTitle: String
  public let tabTitle: String
  public let tabSystemImage: String
  public let historyTitle: String
  public let shareTitle: String
  public let predictionPickerTitle: String
  public let predictButtonTitle: String
  public let allLabelsTitle: String
  public let copiedSessionSuffix: String
  public let predictionModes: [PredictionMode]
  public let classifier: Classifier
  public let labelOptions: [MotionLabelOption]
  public let marker: Marker

  public init(
    screenTitle: String = "Recording",
    tabTitle: String = "Recording",
    tabSystemImage: String = "waveform.path.ecg",
    historyTitle: String = "History",
    shareTitle: String = "Share motion",
    predictionPickerTitle: String = "Prediction",
    predictButtonTitle: String = "Predict",
    allLabelsTitle: String = "All Labels",
    copiedSessionSuffix: String = "Copy",
    predictionModes: [PredictionMode] = [
      PredictionMode(id: "activity", title: "Activity"),
      PredictionMode(id: "events", title: "Events"),
    ],
    classifier: Classifier? = nil,
    labelOptions: [MotionLabelOption] = MotionLearningConfiguration.defaultLabelOptions,
    marker: Marker = Marker()
  ) {
    self.screenTitle = screenTitle
    self.tabTitle = tabTitle
    self.tabSystemImage = tabSystemImage
    self.historyTitle = historyTitle
    self.shareTitle = shareTitle
    self.predictionPickerTitle = predictionPickerTitle
    self.predictButtonTitle = predictButtonTitle
    self.allLabelsTitle = allLabelsTitle
    self.copiedSessionSuffix = copiedSessionSuffix
    self.predictionModes = predictionModes
    self.classifier = classifier ?? Classifier.defaultValue()
    self.labelOptions = labelOptions.sorted(by: { $0.value < $1.value })
    self.marker = marker
  }

  public static let defaultLabelOptions: [MotionLabelOption] = [
    .init(value: -1, storedLabel: "-1", displayName: "Unknown"),
    .init(value: 0, storedLabel: "0", displayName: "None"),
    .init(value: 1, storedLabel: "1", displayName: "Single"),
    .init(value: 2, storedLabel: "2", displayName: "Double"),
  ]
}

extension MotionLearningConfiguration {
  var defaultMode: PredictionMode {
    predictionModes.first ?? PredictionMode(id: "default", title: "Default")
  }

  var labelValueRange: ClosedRange<Int> {
    let values = labelOptions.map(\.value)
    guard let minValue = values.min(), let maxValue = values.max() else { return 0...0 }
    return minValue...maxValue
  }

  func labelOption(forStoredLabel label: String?) -> MotionLabelOption? {
    guard let label else { return nil }
    return labelOptions.first(where: { $0.storedLabel == label })
  }

  func displayName(forStoredLabel label: String?) -> String? {
    labelOption(forStoredLabel: label)?.displayName
  }

  func storedLabel(forValue value: Int) -> String {
    if let match = labelOptions.first(where: { $0.value == value }) {
      return match.storedLabel
    }
    if let nearest = labelOptions.min(by: { abs($0.value - value) < abs($1.value - value) }) {
      return nearest.storedLabel
    }
    return "\(value)"
  }

  func value(forStoredLabel label: String?) -> Int {
    if let label, let option = labelOptions.first(where: { $0.storedLabel == label }) {
      return option.value
    }
    return labelValueRange.lowerBound
  }

  func markerCount(forStoredLabel label: String?) -> Int {
    guard let label else { return 0 }
    if let option = labelOptions.first(where: { $0.storedLabel == label }) {
      return max(0, option.value)
    }
    if let numeric = Int(label) {
      return max(0, numeric)
    }
    return 0
  }

  func storedLabel(forMarkerCount markerCount: Int) -> String {
    let maxOptionValue = labelOptions.map(\.value).max() ?? markerCount
    let clamped = min(max(0, markerCount), max(0, maxOptionValue))
    if let option = labelOptions.first(where: { $0.value == clamped }) {
      return option.storedLabel
    }
    return "\(clamped)"
  }
}
