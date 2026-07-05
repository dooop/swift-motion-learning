//
//  MotionRecordingService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import Foundation
import os

#if os(iOS) || os(watchOS)
  import CoreMotion
#endif

public actor MotionRecordingService {
  private static let logger = Logger(
    subsystem: "swift-motion-learning", category: "MotionRecordingService")

  #if os(iOS) || os(watchOS)
    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()
  #endif
  private let configuration: MotionRecorderConfiguration

  private var buffer: [MotionSensorData] = []
  private var continuations: [UUID: AsyncStream<MotionChunk>.Continuation] = [:]
  private var isRecording = false
  /// Wall-clock date of the device boot instant. `CMDeviceMotion.timestamp`
  /// is seconds since boot; adding it to this date yields the sample's
  /// wall-clock time, so chunk timestamps mark the window *start*.
  private var bootDate: Date?

  private var chunkSize: Int {
    max(1, Int(round(configuration.windowDuration / configuration.sampleInterval)))
  }

  public init(
    configuration: MotionRecorderConfiguration = MotionRecorderConfiguration()
  ) {
    self.configuration = configuration
    #if os(iOS) || os(watchOS)
      queue.qualityOfService = .userInitiated
    #endif
  }

  public func updates() -> AsyncStream<MotionChunk> {
    let id = UUID()
    return AsyncStream { continuation in
      Task { [weak self] in
        guard let self else { return }
        await self.registerContinuation(id: id, continuation: continuation)
      }
    }
  }

  public func start() async {
    #if os(iOS) || os(watchOS)
      guard !isRecording else { return }
      guard motionManager.isDeviceMotionAvailable else {
        Self.logger.error("Device motion is not available; recording not started.")
        return
      }

      isRecording = true
      buffer.removeAll(keepingCapacity: true)
      bootDate = Date(timeIntervalSinceNow: -ProcessInfo.processInfo.systemUptime)
      motionManager.deviceMotionUpdateInterval = configuration.sampleInterval
      motionManager.startDeviceMotionUpdates(to: queue) { [weak self] motion, error in
        guard let recorder = self else { return }
        if let error {
          Self.logger.error("Device motion update failed: \(error.localizedDescription)")
          return
        }
        guard let motion else { return }
        let sample = MotionSensorData(
          id: UUID(),
          timestamp: motion.timestamp,
          accelerationX: motion.userAcceleration.x,
          accelerationY: motion.userAcceleration.y,
          accelerationZ: motion.userAcceleration.z,
          rotationX: motion.rotationRate.x,
          rotationY: motion.rotationRate.y,
          rotationZ: motion.rotationRate.z)
        Task { [weak recorder] in
          guard let recorder else { return }
          await recorder.consume(sample: sample)
        }
      }

      #if os(iOS)
        await BackgroundManagementService.startBackground()
      #endif
    #else
      Self.logger.error("Motion recording is not supported on this platform.")
    #endif
  }

  public func stop() async {
    guard isRecording else { return }
    #if os(iOS) || os(watchOS)
      motionManager.stopDeviceMotionUpdates()
    #endif
    buffer.removeAll(keepingCapacity: true)
    isRecording = false

    #if os(iOS)
      await BackgroundManagementService.stopBackground()
    #endif
  }

  public func recording() -> Bool {
    isRecording
  }

  private func registerContinuation(
    id: UUID,
    continuation: AsyncStream<MotionChunk>.Continuation
  ) {
    continuations[id] = continuation
    continuation.onTermination = { [weak self] _ in
      guard let self else { return }
      Task { [weak self] in
        guard let self else { return }
        await self.removeContinuation(id: id)
      }
    }
  }

  private func removeContinuation(id: UUID) {
    continuations.removeValue(forKey: id)
  }

  private func consume(sample: MotionSensorData) {
    guard isRecording else { return }
    buffer.append(sample)

    if buffer.count >= chunkSize {
      let samples = Array(buffer.prefix(chunkSize))
      buffer.removeFirst(chunkSize)
      let windowStart: Date
      if let bootDate, let first = samples.first {
        windowStart = bootDate.addingTimeInterval(first.timestamp)
      } else {
        windowStart = Date(timeIntervalSinceNow: -configuration.windowDuration)
      }
      let chunk = MotionChunk(timestamp: windowStart, samples: samples)
      for continuation in continuations.values {
        continuation.yield(chunk)
      }
    }
  }
}
