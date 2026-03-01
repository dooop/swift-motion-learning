//
//  MotionClassifier.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.04.23.
//

import CoreML
import MotionRecorder

class MotionClassifier {

  private var configuration: MotionLearningConfiguration.Classifier
  private var cachedModels: [String: MLModel] = [:]

  init(configuration: MotionLearningConfiguration.Classifier = .defaultValue()) {
    self.configuration = configuration
  }

  func updateConfiguration(_ configuration: MotionLearningConfiguration.Classifier) {
    self.configuration = configuration
    cachedModels.removeAll()
  }

  func predict(motion: MotionData, mode: PredictionMode) -> Prediction? {
    do {
      guard let model = model(for: mode) else { return nil }

      let sensorData = motion.formatTimestamps()
      let stateIn = try MLMultiArray(shape: [400], dataType: .double)
      let features: [String: MLFeatureValue] = [
        "AccelerationX": MLFeatureValue(
          multiArray: try makeMultiArray(sensorData.map(\.accelerationX))),
        "AccelerationY": MLFeatureValue(
          multiArray: try makeMultiArray(sensorData.map(\.accelerationY))),
        "AccelerationZ": MLFeatureValue(
          multiArray: try makeMultiArray(sensorData.map(\.accelerationZ))),
        "RotationX": MLFeatureValue(multiArray: try makeMultiArray(sensorData.map(\.rotationX))),
        "RotationY": MLFeatureValue(multiArray: try makeMultiArray(sensorData.map(\.rotationY))),
        "RotationZ": MLFeatureValue(multiArray: try makeMultiArray(sensorData.map(\.rotationZ))),
        "stateIn": MLFeatureValue(multiArray: stateIn),
      ]

      let input = try MLDictionaryFeatureProvider(dictionary: features)
      let output = try model.prediction(from: input)

      guard let label = output.featureValue(for: "label")?.stringValue else {
        return nil
      }
      let rawProbability = output.featureValue(for: "labelProbability")?.dictionaryValue[label]
      let probability: Double
      if let value = rawProbability as? Double {
        probability = value
      } else if let value = rawProbability {
        probability = value.doubleValue
      } else {
        probability = 0
      }

      if probability > configuration.probabilityThreshold {
        print("Predict \(label) with \(probability) probability.")
        return Prediction(mode: mode, label: label, probability: probability)
      }
    } catch {
      print("Prediction failed")
    }
    return nil
  }

  private func model(for mode: PredictionMode) -> MLModel? {
    let modelName =
      configuration.modelResourceNameByModeID[mode.id]
      ?? configuration.modelResourceNameByModeID.values.first
    guard let modelName else { return nil }

    if let cached = cachedModels[modelName] {
      return cached
    }

    guard
      let modelUrl = configuration.modelBundle.url(
        forResource: modelName, withExtension: "mlmodelc")
    else {
      return nil
    }

    guard let model = try? MLModel(contentsOf: modelUrl) else {
      return nil
    }

    cachedModels[modelName] = model
    return model
  }

  private func makeMultiArray(_ values: [Double]) throws -> MLMultiArray {
    let array = try MLMultiArray(shape: [NSNumber(value: values.count)], dataType: .double)
    for (index, value) in values.enumerated() {
      array[index] = NSNumber(value: value)
    }
    return array
  }
}
