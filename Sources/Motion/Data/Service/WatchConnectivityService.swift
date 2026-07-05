//
//  WatchConnectivityService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 07.05.23.
//

import Foundation
import os

#if canImport(WatchConnectivity)
  import WatchConnectivity

  private final class WatchConnectivitySessionProxy: NSObject, WCSessionDelegate {
    private static let logger = Logger(
      subsystem: "swift-motion-learning", category: "WatchConnectivity")

    var onCommand: (@Sendable (ConnectivityCommand) -> Void)?

    func session(
      _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
      error: Error?
    ) {
      if let error {
        Self.logger.error("Session activation failed: \(error.localizedDescription)")
      }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
      guard let command = ConnectivityCommand(message: message) else { return }
      onCommand?(command)
    }

    func session(
      _ session: WCSession,
      didReceiveMessage message: [String: Any],
      replyHandler: @escaping ([String: Any]) -> Void
    ) {
      replyHandler(message)
      guard let command = ConnectivityCommand(message: message) else { return }
      onCommand?(command)
    }

    // Queued transfers (guaranteed delivery) arrive here instead of
    // didReceiveMessage when the counterpart was unreachable at send time.
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
      guard let command = ConnectivityCommand(message: userInfo) else { return }
      onCommand?(command)
    }

    #if os(iOS)
      func sessionDidBecomeInactive(_ session: WCSession) {
      }

      func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
      }
    #endif
  }
#endif

public actor WatchConnectivityService {
  private static let logger = Logger(
    subsystem: "swift-motion-learning", category: "WatchConnectivity")

  #if canImport(WatchConnectivity)
    private let session: WCSession?
    private let proxy: WatchConnectivitySessionProxy
  #endif
  private var continuations: [UUID: AsyncStream<ConnectivityCommand>.Continuation] = [:]

  public init() {
    #if canImport(WatchConnectivity)
      let proxy = WatchConnectivitySessionProxy()
      self.proxy = proxy
      if WCSession.isSupported() {
        let defaultSession = WCSession.default
        self.session = defaultSession
        proxy.onCommand = { [weak self] command in
          guard let self else { return }
          Task { await self.broadcast(command) }
        }
        defaultSession.delegate = proxy
        defaultSession.activate()
      } else {
        self.session = nil
      }
    #endif
  }

  public var available: Bool {
    #if canImport(WatchConnectivity)
      return session != nil
    #else
      return false
    #endif
  }

  public func incomingCommands() -> AsyncStream<ConnectivityCommand> {
    let id = UUID()
    return AsyncStream { continuation in
      Task { self.registerContinuation(continuation, for: id) }
    }
  }

  /// Sends immediately when the counterpart is reachable; otherwise queues
  /// the command for guaranteed background delivery so recorded motion data
  /// is never dropped.
  public func send(_ command: ConnectivityCommand) async -> Bool {
    #if canImport(WatchConnectivity)
      guard let session else { return false }

      guard session.isReachable else {
        session.transferUserInfo(command.message)
        return true
      }

      return await withCheckedContinuation { continuation in
        session.sendMessage(
          command.message,
          replyHandler: { _ in
            continuation.resume(returning: true)
          },
          errorHandler: { error in
            Self.logger.error(
              "sendMessage failed, queueing transfer: \(error.localizedDescription)")
            session.transferUserInfo(command.message)
            continuation.resume(returning: true)
          })
      }
    #else
      return false
    #endif
  }

  private func registerContinuation(
    _ continuation: AsyncStream<ConnectivityCommand>.Continuation,
    for id: UUID
  ) {
    continuations[id] = continuation
    continuation.onTermination = { [weak self] _ in
      guard let self else { return }
      Task { await self.unregisterContinuation(for: id) }
    }
  }

  private func unregisterContinuation(for id: UUID) {
    continuations.removeValue(forKey: id)
  }

  private func broadcast(_ command: ConnectivityCommand) {
    for continuation in continuations.values {
      continuation.yield(command)
    }
  }
}
