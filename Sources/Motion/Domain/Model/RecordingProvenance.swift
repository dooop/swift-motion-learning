//
//  RecordingProvenance.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation

/// Capture conditions stored alongside a session so exported training data
/// stays reproducible (sampling config, device, app and model versions).
public struct RecordingProvenance: Codable, Hashable, Sendable {
  public let sampleInterval: TimeInterval
  public let windowDuration: TimeInterval
  public let device: String
  public let appVersion: String?
  public let modelName: String?

  public init(
    sampleInterval: TimeInterval,
    windowDuration: TimeInterval,
    device: String = Device.current.name,
    appVersion: String? = RecordingProvenance.hostAppVersion,
    modelName: String? = nil
  ) {
    self.sampleInterval = sampleInterval
    self.windowDuration = windowDuration
    self.device = device
    self.appVersion = appVersion
    self.modelName = modelName
  }

  public static var hostAppVersion: String? {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
  }
}
