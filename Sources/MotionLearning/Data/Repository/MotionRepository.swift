//
//  MotionRepository.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import Foundation
import Motion
import SwiftData
import os

enum MotionRepositoryError: Error {
  case storageUnavailable
  case sessionNotFound(UUID)
}

/// A single window-label change applied in place (no sample rewrite).
struct WindowLabelUpdate: Sendable {
  let windowID: UUID
  let label: String?
  let source: MotionLabelSource?

  init(windowID: UUID, label: String?, source: MotionLabelSource?) {
    self.windowID = windowID
    self.label = label
    self.source = source
  }
}

actor MotionRepository {
  private static let logger = Logger(
    subsystem: "swift-motion-learning", category: "MotionRepository")

  private let container: ModelContainer?
  let storageState: MotionStorageState

  init(storage: MotionLearningConfiguration.Storage) {
    let schema = Schema([
      MotionSessionRecord.self,
      MotionWindowRecord.self,
      MotionSampleRecord.self,
    ])

    do {
      let configuration = ModelConfiguration(isStoredInMemoryOnly: storage.inMemoryOnly)
      container = try ModelContainer(for: schema, configurations: [configuration])
      storageState = storage.inMemoryOnly ? .inMemoryFallback : .persistent
    } catch {
      Self.logger.error(
        "Persistent store failed to open, falling back to in-memory: \(error.localizedDescription)"
      )
      do {
        let fallbackConfiguration = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [fallbackConfiguration])
        storageState = .inMemoryFallback
      } catch {
        Self.logger.critical("In-memory store failed to open: \(error.localizedDescription)")
        container = nil
        storageState = .unavailable
      }
    }
  }

  // MARK: - Fetching

  func fetchMotions(from startDate: Date, to endDate: Date) throws -> [Motion] {
    let context = try requireContext()
    return try fetchSessions(from: startDate, to: endDate, using: context).map(makeMotion(from:))
  }

  func fetchMotion(id: UUID) throws -> Motion? {
    let context = try requireContext()
    guard let record = try fetchSession(id: id, using: context) else { return nil }
    return makeMotion(from: record)
  }

  /// List metadata only — never touches the sample relationship, so history
  /// screens stay fast for long sessions.
  func fetchSummaries(from startDate: Date, to endDate: Date) throws -> [MotionSessionSummary] {
    let context = try requireContext()
    return try fetchSessions(from: startDate, to: endDate, using: context).map { record in
      var labelCounts: [String: Int] = [:]
      var unlabeled = 0
      var unverified = 0
      for window in record.data {
        if let label = window.label {
          labelCounts[label, default: 0] += 1
          if window.labelSource?.isHuman != true {
            unverified += 1
          }
        } else {
          unlabeled += 1
        }
      }
      return MotionSessionSummary(
        id: record.id,
        timestamp: record.timestamp,
        title: record.title,
        windowCount: record.data.count,
        labelCounts: labelCounts,
        unlabeledCount: unlabeled,
        unverifiedCount: unverified)
    }
  }

  // MARK: - Writing

  /// Upserts a session. When the stored window set matches, only labels,
  /// title, markers, and provenance are updated in place; samples are left
  /// untouched. Otherwise the session is rewritten.
  func saveMotion(_ motion: Motion) throws {
    let context = try requireContext()

    if let existing = try fetchSession(id: motion.id, using: context) {
      let existingIDs = Set(existing.data.map(\.id))
      let incomingIDs = Set(motion.data.map(\.id))
      if existingIDs == incomingIDs && !incomingIDs.isEmpty {
        existing.title = motion.title
        existing.markers = motion.markers
        existing.apply(provenance: motion.provenance)
        let windowsByID = Dictionary(
          existing.data.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for data in motion.data {
          guard let window = windowsByID[data.id] else { continue }
          window.label = data.label
          window.apply(labelSource: data.labelSource)
        }
        try save(context)
        return
      }
      context.delete(existing)
    }

    context.insert(makeSessionRecord(from: motion))
    try save(context)
  }

  /// Incremental persistence during recording: creates the session on first
  /// call and appends one window (with samples) per chunk.
  func appendWindow(_ data: MotionData, to motion: Motion) throws {
    let context = try requireContext()

    let session: MotionSessionRecord
    if let existing = try fetchSession(id: motion.id, using: context) {
      session = existing
    } else {
      session = MotionSessionRecord(
        id: motion.id,
        timestamp: motion.timestamp,
        title: motion.title,
        markers: motion.markers,
        provenance: motion.provenance,
        data: [])
      context.insert(session)
    }

    let window = makeWindowRecord(from: data)
    window.session = session
    context.insert(window)
    try save(context)
  }

  func updateSession(id: UUID, title: String?, markers: [Date]) throws {
    let context = try requireContext()
    guard let session = try fetchSession(id: id, using: context) else {
      throw MotionRepositoryError.sessionNotFound(id)
    }
    session.title = title
    session.markers = markers
    try save(context)
  }

  func updateWindowLabels(sessionID: UUID, updates: [WindowLabelUpdate]) throws {
    guard !updates.isEmpty else { return }
    let context = try requireContext()
    guard let session = try fetchSession(id: sessionID, using: context) else {
      throw MotionRepositoryError.sessionNotFound(sessionID)
    }
    let windowsByID = Dictionary(
      session.data.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    for update in updates {
      guard let window = windowsByID[update.windowID] else { continue }
      window.label = update.label
      window.apply(labelSource: update.source)
    }
    try save(context)
  }

  func deleteMotion(id: UUID) throws {
    let context = try requireContext()
    guard let session = try fetchSession(id: id, using: context) else { return }
    context.delete(session)
    try save(context)
  }

  // MARK: - Internals

  private func requireContext() throws -> ModelContext {
    guard let container else { throw MotionRepositoryError.storageUnavailable }
    return ModelContext(container)
  }

  private func save(_ context: ModelContext) throws {
    do {
      try context.save()
    } catch {
      Self.logger.error("Save failed: \(error.localizedDescription)")
      throw error
    }
  }

  private func fetchSession(id: UUID, using context: ModelContext) throws -> MotionSessionRecord? {
    let predicate = #Predicate<MotionSessionRecord> { $0.id == id }
    var descriptor = FetchDescriptor<MotionSessionRecord>(predicate: predicate)
    descriptor.fetchLimit = 1
    return try context.fetch(descriptor).first
  }

  private func fetchSessions(
    from startDate: Date, to endDate: Date, using context: ModelContext
  ) throws -> [MotionSessionRecord] {
    let predicate = #Predicate<MotionSessionRecord> {
      $0.timestamp >= startDate && $0.timestamp <= endDate
    }
    var descriptor = FetchDescriptor<MotionSessionRecord>(
      predicate: predicate,
      sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
    )
    descriptor.includePendingChanges = false
    return try context.fetch(descriptor)
  }

  private func makeMotion(from record: MotionSessionRecord) -> Motion {
    Motion(
      id: record.id,
      timestamp: record.timestamp,
      title: record.title,
      data: record.data.sorted(by: { $0.timestamp < $1.timestamp }).map { window in
        MotionData(
          id: window.id,
          label: window.label,
          labelSource: window.labelSource,
          device: window.device,
          timestamp: window.timestamp,
          data: window.sensorData.sorted(by: { $0.timestamp < $1.timestamp }).map { sample in
            MotionSensorData(
              id: sample.id,
              timestamp: sample.timestamp,
              accelerationX: sample.accelerationX,
              accelerationY: sample.accelerationY,
              accelerationZ: sample.accelerationZ,
              rotationX: sample.rotationX,
              rotationY: sample.rotationY,
              rotationZ: sample.rotationZ)
          })
      },
      markers: record.markers,
      provenance: record.provenance)
  }

  private func makeSessionRecord(from motion: Motion) -> MotionSessionRecord {
    MotionSessionRecord(
      id: motion.id,
      timestamp: motion.timestamp,
      title: motion.title,
      markers: motion.markers,
      provenance: motion.provenance,
      data: motion.data.map(makeWindowRecord(from:)))
  }

  private func makeWindowRecord(from data: MotionData) -> MotionWindowRecord {
    MotionWindowRecord(
      id: data.id,
      label: data.label,
      labelSource: data.labelSource,
      device: data.device,
      timestamp: data.timestamp,
      sensorData: data.data.map { sensorData in
        MotionSampleRecord(
          id: sensorData.id,
          timestamp: sensorData.timestamp,
          accelerationX: sensorData.accelerationX,
          accelerationY: sensorData.accelerationY,
          accelerationZ: sensorData.accelerationZ,
          rotationX: sensorData.rotationX,
          rotationY: sensorData.rotationY,
          rotationZ: sensorData.rotationZ)
      })
  }
}
