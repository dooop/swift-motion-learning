//
//  MotionRecordingService.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import CoreMotion
import Foundation

public actor MotionRecordingService {
  public static let windowDurationSeconds: Double = 1.0

  private let motionManager = CMMotionManager()
  private let queue = OperationQueue()
  private let configuration: MotionRecorderConfiguration

  private var buffer: [MotionSensorData] = []
  private var continuations: [UUID: AsyncStream<MotionChunk>.Continuation] = [:]
  private var isRecording = false

  private var chunkSize: Int {
    max(1, Int(round(configuration.windowDuration / configuration.sampleInterval)))
  }

  public init(
    configuration: MotionRecorderConfiguration = MotionRecorderConfiguration()
  ) {
    self.configuration = configuration
    queue.qualityOfService = .userInitiated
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
    guard motionManager.isDeviceMotionAvailable, !isRecording else { return }

    isRecording = true
    buffer.removeAll(keepingCapacity: true)
    motionManager.deviceMotionUpdateInterval = configuration.sampleInterval
    motionManager.startDeviceMotionUpdates(to: queue) { [weak self] motion, error in
      guard let recorder = self, error == nil, let motion else { return }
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
  }

  public func stop() async {
    guard isRecording else { return }
    motionManager.stopDeviceMotionUpdates()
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
      let chunk = MotionChunk(timestamp: Date(), samples: Array(buffer.prefix(chunkSize)))
      buffer.removeFirst(chunkSize)
      for continuation in continuations.values {
        continuation.yield(chunk)
      }
    }
  }
}
