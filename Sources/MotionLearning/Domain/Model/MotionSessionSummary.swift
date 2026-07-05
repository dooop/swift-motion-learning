//
//  MotionSessionSummary.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation

/// Lightweight session metadata for list UIs — fetched without loading
/// any sensor samples.
struct MotionSessionSummary: Identifiable, Hashable, Sendable {
  let id: UUID
  let timestamp: Date
  let title: String?
  let windowCount: Int
  /// Stored label -> number of windows carrying it.
  let labelCounts: [String: Int]
  let unlabeledCount: Int
  /// Windows whose label is model output that no human has confirmed yet.
  let unverifiedCount: Int

  var needsReview: Bool {
    unlabeledCount > 0 || unverifiedCount > 0
  }
}
