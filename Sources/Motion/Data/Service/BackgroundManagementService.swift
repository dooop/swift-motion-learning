//
//  BackgroundManagementService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 07.05.23.
//

#if os(iOS)
  import UIKit

  final class BackgroundManagementService {
    @MainActor
    private static let shared = BackgroundManagementService()

    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    private var backgroundCompletion: (() -> Void)?
    private var observing = false

    @MainActor
    static func startBackground(_ completion: (() -> Void)? = nil) {
      shared.startBackground(completion)
    }

    @MainActor
    static func stopBackground() {
      shared.stopBackground()
    }

    @MainActor
    func startBackground(_ completion: (() -> Void)? = nil) {
      backgroundCompletion = completion
      UIApplication.shared.isIdleTimerDisabled = true
      guard !observing else { return }
      observing = true
      NotificationCenter.default.addObserver(
        self, selector: #selector(startBackgroundTask),
        name: UIApplication.didEnterBackgroundNotification,
        object: nil)
    }

    @MainActor
    func stopBackground() {
      UIApplication.shared.isIdleTimerDisabled = false
      if observing {
        NotificationCenter.default.removeObserver(
          self,
          name: UIApplication.didEnterBackgroundNotification,
          object: nil)
        observing = false
      }

      if backgroundTask != .invalid {
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
      }

      backgroundCompletion?()
      backgroundCompletion = nil
    }

    @MainActor
    @objc private func startBackgroundTask() {
      // Start a background task when the app enters the background
      backgroundTask = UIApplication.shared.beginBackgroundTask { [weak self] in
        Task { @MainActor in
          guard let self else { return }
          self.stopBackground()
        }
      }
    }
  }
#endif
