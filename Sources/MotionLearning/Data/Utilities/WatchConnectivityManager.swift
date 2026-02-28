//
//  WatchConnectivityManager.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 07.05.23.
//

import WatchConnectivity

enum Connectivity: String {
  case record, motion
  var command: String {
    rawValue
  }
}

protocol WatchConnectivityDelegate: AnyObject {
  func watchConnectivityReceived(message: [String: Any])
}

class WatchConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {

  var session: WCSession
  weak var delegate: WatchConnectivityDelegate?

  @MainActor static let shared = WatchConnectivityManager()

  override private init() {
    session = WCSession.default
    super.init()
    if WCSession.isSupported() {
      session.delegate = self
      session.activate()
    }
  }

  var available: Bool {
    return WCSession.isSupported()
  }

  func session(
    _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
    error: Error?
  ) {
    // Handle activation completion
  }

  func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    delegate?.watchConnectivityReceived(message: message)
  }

  func session(
    _ session: WCSession,
    didReceiveMessage message: [String: Any],
    replyHandler: @escaping ([String: Any]) -> Void
  ) {
    replyHandler(message)
    delegate?.watchConnectivityReceived(message: message)
  }

  func sendMessage(_ message: [String: Any], completion: ((Bool) -> Void)? = nil) {
    session.sendMessage(
      message,
      replyHandler: { _ in
        completion?(true)
      }
    ) { error in
      // Handle errors
      print(error)
      completion?(false)
    }
  }

  #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {
      print("\(#function): activationState = \(session.activationState.rawValue)")
    }

    func sessionDidDeactivate(_ session: WCSession) {
      // Activate the new session after having switched to a new watch.
      session.activate()
    }
  #endif
}
