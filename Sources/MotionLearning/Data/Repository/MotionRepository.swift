//
//  MotionRepository.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import CoreData
import CoreMotion
import MotionRecorder

class MotionRepository {

  private lazy var persistentContainer: NSPersistentContainer = {
    let container = NSPersistentContainer(name: "MotionModel")
    container.loadPersistentStores { (_, error) in
      if let error = error {
        fatalError("Failed to load persistent stores: \(error)")
      }
    }
    return container
  }()

  private var context: NSManagedObjectContext {
    return persistentContainer.viewContext
  }

  func fetchMotions(from startDate: Date, to endDate: Date) -> [Motion] {
    let fetchRequest: NSFetchRequest<MotionEntity> = MotionEntity.fetchRequest()
    fetchRequest.predicate = NSPredicate(
      format: "timestamp >= %@ AND timestamp <= %@",
      startDate as NSDate,
      endDate as NSDate)

    do {
      let results = try context.fetch(fetchRequest)
      return results.map { result in
        let motionData = result.data?.array as? [MotionDataEntity] ?? []
        return Motion(
          id: result.uuid!,
          timestamp: result.timestamp!,
          title: result.title,
          data: motionData.map { motion in
            let sensorData = motion.sensorData?.array as? [MotionSensorDataEntity] ?? []
            return MotionData(
              label: motion.label,
              device: motion.device ?? Device.current.name,
              timestamp: motion.timestamp!,
              data: sensorData.map({
                MotionSensorData(
                  id: $0.uuid ?? UUID(),
                  timestamp: $0.timestamp,
                  accelerationX: $0.accelerationX,
                  accelerationY: $0.accelerationY,
                  accelerationZ: $0.accelerationZ,
                  rotationX: $0.rotationX,
                  rotationY: $0.rotationY,
                  rotationZ: $0.rotationZ)
              }))
          }
        )
      }.sorted(by: { $0.timestamp > $1.timestamp })
    } catch {
      print("Error fetching MotionEntities: \(error)")
      return []
    }
  }

  func saveMotion(_ motion: Motion) {
    deleteMotion(motion)
    let entity =
      NSEntityDescription
      .insertNewObject(forEntityName: "MotionEntity", into: context) as! MotionEntity

    entity.uuid = motion.id
    entity.title = motion.title
    entity.timestamp = motion.timestamp

    for data in motion.data {
      let motionDataEntity =
        NSEntityDescription
        .insertNewObject(forEntityName: "MotionDataEntity", into: context) as! MotionDataEntity
      motionDataEntity.label = data.label
      motionDataEntity.device = data.device
      motionDataEntity.timestamp = data.timestamp

      for sensorData in data.data {
        let motionSensorDataEntity =
          NSEntityDescription
          .insertNewObject(forEntityName: "MotionSensorDataEntity", into: context)
          as! MotionSensorDataEntity
        motionSensorDataEntity.uuid = sensorData.id
        motionSensorDataEntity.timestamp = sensorData.timestamp
        motionSensorDataEntity.accelerationX = sensorData.accelerationX
        motionSensorDataEntity.accelerationY = sensorData.accelerationY
        motionSensorDataEntity.accelerationZ = sensorData.accelerationZ
        motionSensorDataEntity.rotationX = sensorData.rotationX
        motionSensorDataEntity.rotationY = sensorData.rotationY
        motionSensorDataEntity.rotationZ = sensorData.rotationZ
        motionDataEntity.addToSensorData(motionSensorDataEntity)
      }

      entity.addToData(motionDataEntity)
    }

    do {
      try context.save()
    } catch {
      print("Error saving MotionEntity: \(error)")
    }
  }

  func deleteMotion(_ motion: Motion) {
    let fetchRequest: NSFetchRequest<MotionEntity> = MotionEntity.fetchRequest()
    fetchRequest.predicate = NSPredicate(format: "uuid == %@", motion.id as CVarArg)

    do {
      let results = try context.fetch(fetchRequest)
      for result in results {
        context.delete(result)
      }
      try context.save()
    } catch {
      print("Error deleting MotionEntity: \(error)")
    }
  }
}
