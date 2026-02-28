//
//  MotionClassifier.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.04.23.
//

import CoreML
import MotionRecorder

class MotionClassifier {

  private let probabilityThreshold = 0.7

  private lazy var phoneSkateClassifier: SkateClassifier? = {
    guard let modelUrl = Bundle.main.url(forResource: "SkateClassifier", withExtension: "mlmodelc")
    else {
      return nil
    }
    return try? SkateClassifier(contentsOf: modelUrl)
  }()

  //    private lazy var phoneSkatePushClassifier: SkateClassifier? = {
  //        guard let modelUrl = Bundle.main.url(forResource: "SkateClassifier", withExtension: "mlmodelc")else {
  //            return nil
  //        }
  //        return try? SkateClassifier(contentsOf: modelUrl)
  //    }()
  //
  //    private lazy var watchSkateClassifier: WatchSkateClassifier? = {
  //        guard let modelUrl = Bundle.main.url(forResource: "WatchSkateClassifier", withExtension: "mlmodelc") else {
  //            return nil
  //        }
  //        return try? WatchSkateClassifier(contentsOf: modelUrl)
  //    }()
  //
  //    private lazy var watchSkatePushClassifier: WatchSkatePushClassifier? = {
  //        guard let modelUrl = Bundle.main.url(forResource: "WatchSkatePushClassifier", withExtension: "mlmodelc")else {
  //            return nil
  //        }
  //        return try? WatchSkatePushClassifier(contentsOf: modelUrl)
  //    }()

  func predict(motion: MotionData, mode: Prediction.Mode = .skate) -> Prediction? {
    do {
      let sensorData = motion.formatTimestamps()
      let accelerationX = try MLMultiArray(sensorData.map({ $0.accelerationX }))
      let accelerationY = try MLMultiArray(sensorData.map({ $0.accelerationY }))
      let accelerationZ = try MLMultiArray(sensorData.map({ $0.accelerationZ }))
      let rotationX = try MLMultiArray(sensorData.map({ $0.rotationX }))
      let rotationY = try MLMultiArray(sensorData.map({ $0.rotationY }))
      let rotationZ = try MLMultiArray(sensorData.map({ $0.rotationZ }))

      let stateIn = try MLMultiArray(shape: [400], dataType: .double)
      var label: String?
      var probability: Double?

      switch Device(rawValue: motion.device) {
      case .phone:
        switch mode {
        case .skate:
          let prediction = try self.phoneSkateClassifier?.prediction(
            AccelerationX: accelerationX,
            AccelerationY: accelerationY,
            AccelerationZ: accelerationZ,
            RotationX: rotationX,
            RotationY: rotationY,
            RotationZ: rotationZ,
            stateIn: stateIn)
          label = prediction?.label
          probability = prediction?.labelProbability[label ?? ""]
        case .push:
          let prediction = try self.phoneSkateClassifier?.prediction(
            AccelerationX: accelerationX,
            AccelerationY: accelerationY,
            AccelerationZ: accelerationZ,
            RotationX: rotationX,
            RotationY: rotationY,
            RotationZ: rotationZ,
            stateIn: stateIn)
          label = prediction?.label
          probability = prediction?.labelProbability[label ?? ""]
        }
      case .watch:
        switch mode {
        case .skate:
          let prediction = try self.phoneSkateClassifier?.prediction(
            AccelerationX: accelerationX,
            AccelerationY: accelerationY,
            AccelerationZ: accelerationZ,
            RotationX: rotationX,
            RotationY: rotationY,
            RotationZ: rotationZ,
            stateIn: stateIn)
          label = prediction?.label
          probability = prediction?.labelProbability[label ?? ""]
        case .push:
          let prediction = try self.phoneSkateClassifier?.prediction(
            AccelerationX: accelerationX,
            AccelerationY: accelerationY,
            AccelerationZ: accelerationZ,
            RotationX: rotationX,
            RotationY: rotationY,
            RotationZ: rotationZ,
            stateIn: stateIn)
          label = prediction?.label
          probability = prediction?.labelProbability[label ?? ""]

        }
      default:
        print("Unknown Device \(motion.device)")
        return nil
      }

      if let label, let probability, probability > probabilityThreshold {
        print("Predict \(label) with \(probability) probability.")
        return Prediction(mode: mode, label: label, probability: probability)
      }
    } catch {
      print("Prediction failed")
    }
    return nil
  }
}
