//
//  WatchConnectivityService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 07.05.23.
//

import WatchConnectivity

public protocol WatchConnectivityDelegate: AnyObject {
  func watchConnectivityReceived(message: [String: Any])
}

public class WatchConnectivityService: NSObject, ObservableObject, WCSessionDelegate {

  var session: WCSession
  public weak var delegate: WatchConnectivityDelegate?

  @MainActor public static let shared = WatchConnectivityService()

  override private init() {
    session = WCSession.default
    super.init()
    if WCSession.isSupported() {
      session.delegate = self
      session.activate()
    }
  }

  public var available: Bool {
    return WCSession.isSupported()
  }

  public func session(
    _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
    error: Error?
  ) {
    // Handle activation completion
  }

  public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    delegate?.watchConnectivityReceived(message: message)
  }

  public func session(
    _ session: WCSession,
    didReceiveMessage message: [String: Any],
    replyHandler: @escaping ([String: Any]) -> Void
  ) {
    replyHandler(message)
    delegate?.watchConnectivityReceived(message: message)
  }

  public func sendMessage(_ message: [String: Any], completion: ((Bool) -> Void)? = nil) {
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
    public func sessionDidBecomeInactive(_ session: WCSession) {
      print("\(#function): activationState = \(session.activationState.rawValue)")
    }

    public func sessionDidDeactivate(_ session: WCSession) {
      // Activate the new session after having switched to a new watch.
      session.activate()
    }
  #endif
}
