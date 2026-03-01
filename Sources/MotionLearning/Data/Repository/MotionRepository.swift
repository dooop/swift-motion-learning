//
//  MotionRepository.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import Foundation
import Motion
import SwiftData

actor MotionRepository {
  private let container: ModelContainer?

  init(storage: MotionLearningConfiguration.Storage) {
    let schema = Schema([
      MotionSessionRecord.self,
      MotionWindowRecord.self,
      MotionSampleRecord.self,
    ])

    do {
      let configuration = ModelConfiguration(isStoredInMemoryOnly: storage.inMemoryOnly)
      container = try ModelContainer(for: schema, configurations: [configuration])
    } catch {
      do {
        let fallbackConfiguration = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [fallbackConfiguration])
      } catch {
        container = nil
      }
    }
  }

  func fetchMotions(from startDate: Date, to endDate: Date) -> [Motion] {
    guard let container else { return [] }
    let context = ModelContext(container)
    let predicate = #Predicate<MotionSessionRecord> {
      $0.timestamp >= startDate && $0.timestamp <= endDate
    }
    var descriptor = FetchDescriptor<MotionSessionRecord>(
      predicate: predicate,
      sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
    )
    descriptor.includePendingChanges = false

    do {
      return try context.fetch(descriptor).map {
        Motion(
          id: $0.id,
          timestamp: $0.timestamp,
          title: $0.title,
          data: $0.data.sorted(by: { $0.timestamp < $1.timestamp }).map {
            MotionData(
              label: $0.label,
              device: $0.device,
              timestamp: $0.timestamp,
              data: $0.sensorData.map {
                MotionSensorData(
                  id: $0.id,
                  timestamp: $0.timestamp,
                  accelerationX: $0.accelerationX,
                  accelerationY: $0.accelerationY,
                  accelerationZ: $0.accelerationZ,
                  rotationX: $0.rotationX,
                  rotationY: $0.rotationY,
                  rotationZ: $0.rotationZ)
              })
          })
      }
    } catch {
      return []
    }
  }

  func saveMotion(_ motion: Motion) {
    guard let container else { return }
    let context = ModelContext(container)
    deleteMotion(motion, using: context)

    let record = MotionSessionRecord(
      id: motion.id,
      timestamp: motion.timestamp,
      title: motion.title,
      data: motion.data.map { data in
        MotionWindowRecord(
          label: data.label,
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
      })

    context.insert(record)
    do {
      try context.save()
    } catch {
    }
  }

  func deleteMotion(_ motion: Motion) {
    guard let container else { return }
    let context = ModelContext(container)
    deleteMotion(motion, using: context)
    do {
      try context.save()
    } catch {
    }
  }

  private func deleteMotion(_ motion: Motion, using context: ModelContext) {
    let predicate = #Predicate<MotionSessionRecord> {
      $0.id == motion.id
    }
    let descriptor = FetchDescriptor<MotionSessionRecord>(predicate: predicate)
    do {
      let matches = try context.fetch(descriptor)
      for match in matches {
        context.delete(match)
      }
    } catch {
    }
  }
}
