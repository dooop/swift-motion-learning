//
//  BackgroundManager.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 07.05.23.
//

#if os(iOS)
  import UIKit

  @MainActor
  class BackgroundManager {

    static let shared = BackgroundManager()

    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    private var backgroundCompletion: (() -> Void)?

    func startBackground(_ completion: (() -> Void)? = nil) {
      backgroundCompletion = completion
      UIApplication.shared.isIdleTimerDisabled = true
      NotificationCenter.default.addObserver(
        self, selector: #selector(startBackgroundTask),
        name: UIApplication.didEnterBackgroundNotification,
        object: nil)
    }

    func stopBackground() {
      UIApplication.shared.isIdleTimerDisabled = false
      NotificationCenter.default.removeObserver(
        self,
        name: UIApplication.didEnterBackgroundNotification,
        object: nil)
      backgroundCompletion?()
      backgroundCompletion = nil
    }

    @objc private func startBackgroundTask() {
      // Start a background task when the app enters the background
      backgroundTask = UIApplication.shared.beginBackgroundTask { [weak self] in
        Task { @MainActor in
          guard let self else { return }
          self.stopBackground()
          UIApplication.shared.endBackgroundTask(self.backgroundTask)
          self.backgroundTask = .invalid
        }
      }
    }
  }
#endif
