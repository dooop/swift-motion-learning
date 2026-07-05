//
//  MotionLearningConfiguration.swift
//  swift-motion-learning
//
//  Created by Codex on 28.02.26.
//

import Foundation

public struct MotionLearningConfiguration {
  public struct Recording: Sendable {
    public let sampleInterval: TimeInterval
    public let windowDuration: TimeInterval
    public let soundOnByDefault: Bool
    public let syncWatchByDefault: Bool

    public init(
      sampleInterval: TimeInterval = 0.02,
      windowDuration: TimeInterval = 1.0,
      soundOnByDefault: Bool = false,
      syncWatchByDefault: Bool = false
    ) {
      self.sampleInterval = sampleInterval
      self.windowDuration = windowDuration
      self.soundOnByDefault = soundOnByDefault
      self.syncWatchByDefault = syncWatchByDefault
    }
  }

  public struct Storage: Sendable {
    public let inMemoryOnly: Bool

    public init(inMemoryOnly: Bool = false) {
      self.inMemoryOnly = inMemoryOnly
    }
  }

  public struct Classifier: @unchecked Sendable {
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

  public struct Prediction: @unchecked Sendable {
    public let modes: [PredictionMode]
    public let defaultModeID: String?
    public let classifier: Classifier

    public init(
      modes: [PredictionMode] = [
        PredictionMode(id: "activity", title: "Activity"),
        PredictionMode(id: "events", title: "Events"),
      ],
      defaultModeID: String? = nil,
      classifier: Classifier = .defaultValue()
    ) {
      self.modes = modes
      self.defaultModeID = defaultModeID
      self.classifier = classifier
    }
  }

  public struct UI: Sendable {
    public let screenTitle: String
    public let tabTitle: String
    public let tabSystemImage: String
    public let historyTitle: String
    public let shareTitle: String
    public let predictionPickerTitle: String
    public let predictButtonTitle: String
    public let allLabelsTitle: String
    public let eventButtonTitle: String
    public let reviewTitle: String
    public let acceptPredictionTitle: String
    public let needsReviewFilterTitle: String
    public let exportTitle: String
    public let deleteAlertTitle: String
    public let deleteAlertMessage: String
    public let storageWarningText: String

    public init(
      screenTitle: String = "Recording",
      tabTitle: String = "Recording",
      tabSystemImage: String = "waveform.path.ecg",
      historyTitle: String = "History",
      shareTitle: String = "Share motion",
      predictionPickerTitle: String = "Prediction",
      predictButtonTitle: String = "Predict",
      allLabelsTitle: String = "All Labels",
      eventButtonTitle: String = "Mark Event",
      reviewTitle: String = "Review",
      acceptPredictionTitle: String = "Accept",
      needsReviewFilterTitle: String = "Needs review",
      exportTitle: String = "Export CSV",
      deleteAlertTitle: String = "Delete Recording",
      deleteAlertMessage: String = "Do you want to delete this recording permanently?",
      storageWarningText: String =
        "Storage is unavailable — recordings will be lost when the app closes."
    ) {
      self.screenTitle = screenTitle
      self.tabTitle = tabTitle
      self.tabSystemImage = tabSystemImage
      self.historyTitle = historyTitle
      self.shareTitle = shareTitle
      self.predictionPickerTitle = predictionPickerTitle
      self.predictButtonTitle = predictButtonTitle
      self.allLabelsTitle = allLabelsTitle
      self.eventButtonTitle = eventButtonTitle
      self.reviewTitle = reviewTitle
      self.acceptPredictionTitle = acceptPredictionTitle
      self.needsReviewFilterTitle = needsReviewFilterTitle
      self.exportTitle = exportTitle
      self.deleteAlertTitle = deleteAlertTitle
      self.deleteAlertMessage = deleteAlertMessage
      self.storageWarningText = storageWarningText
    }
  }

  public struct Marker: Sendable {
    public let sectionTitle: String
    public let emptyStateText: String
    public let markerTitle: String
    public let markerListItemTitle: String
    public let markerAccessibilityTitle: String
    public let applyLabelsTitle: String

    public init(
      sectionTitle: String = "Detected markers",
      emptyStateText: String = "No markers. Drag in the chart to add or move markers.",
      markerTitle: String = "Marker",
      markerListItemTitle: String = "Marker",
      markerAccessibilityTitle: String = "Marker",
      applyLabelsTitle: String = "Apply labels from markers"
    ) {
      self.sectionTitle = sectionTitle
      self.emptyStateText = emptyStateText
      self.markerTitle = markerTitle
      self.markerListItemTitle = markerListItemTitle
      self.markerAccessibilityTitle = markerAccessibilityTitle
      self.applyLabelsTitle = applyLabelsTitle
    }
  }

  public let recording: Recording
  public let storage: Storage
  public let prediction: Prediction
  public let ui: UI
  public let labelOptions: [MotionLabelOption]
  public let marker: Marker

  public init(
    recording: Recording = Recording(),
    storage: Storage = Storage(),
    prediction: Prediction = Prediction(),
    ui: UI = UI(),
    labelOptions: [MotionLabelOption] = MotionLearningConfiguration.defaultLabelOptions,
    marker: Marker = Marker()
  ) {
    self.recording = recording
    self.storage = storage
    self.prediction = prediction
    self.ui = ui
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
  var classifier: Classifier {
    prediction.classifier
  }

  var screenTitle: String {
    ui.screenTitle
  }

  var tabTitle: String {
    ui.tabTitle
  }

  var tabSystemImage: String {
    ui.tabSystemImage
  }

  var historyTitle: String {
    ui.historyTitle
  }

  var shareTitle: String {
    ui.shareTitle
  }

  var predictionPickerTitle: String {
    ui.predictionPickerTitle
  }

  var predictButtonTitle: String {
    ui.predictButtonTitle
  }

  var allLabelsTitle: String {
    ui.allLabelsTitle
  }

  var predictionModes: [PredictionMode] {
    prediction.modes
  }

  var defaultMode: PredictionMode {
    if let id = prediction.defaultModeID,
      let mode = prediction.modes.first(where: { $0.id == id })
    {
      return mode
    }
    return prediction.modes.first ?? PredictionMode(id: "default", title: "Default")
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
