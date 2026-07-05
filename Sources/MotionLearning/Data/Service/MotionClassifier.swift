//
//  MotionClassifier.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.04.23.
//

import CoreML
import Motion
import os

protocol MotionClassifying: Sendable {
  func predict(motion: MotionData, mode: PredictionMode) async -> Prediction?
  func updateConfiguration(_ configuration: MotionLearningConfiguration.Classifier) async
}

actor MotionClassifier: MotionClassifying {
  private static let logger = Logger(
    subsystem: "swift-motion-learning", category: "MotionClassifier")

  /// Feature interface produced by a Create ML recurrent activity classifier.
  private static let sensorFeatureNames = [
    "AccelerationX", "AccelerationY", "AccelerationZ",
    "RotationX", "RotationY", "RotationZ",
  ]
  private static let stateFeatureName = "stateIn"
  private static let labelOutputName = "label"
  private static let probabilityOutputName = "labelProbability"
  private static let defaultStateShape: [NSNumber] = [400]

  private struct LoadedModel {
    let model: MLModel
    let stateShape: [NSNumber]
  }

  private var configuration: MotionLearningConfiguration.Classifier
  private var cachedModels: [String: LoadedModel] = [:]

  init(configuration: MotionLearningConfiguration.Classifier = .defaultValue()) {
    self.configuration = configuration
  }

  func updateConfiguration(_ configuration: MotionLearningConfiguration.Classifier) {
    self.configuration = configuration
    cachedModels.removeAll()
  }

  func predict(motion: MotionData, mode: PredictionMode) -> Prediction? {
    guard let (modelName, loaded) = model(for: mode) else { return nil }
    do {
      let sensorData = motion.formatTimestamps()
      let stateIn = try MLMultiArray(shape: loaded.stateShape, dataType: .double)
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
        Self.stateFeatureName: MLFeatureValue(multiArray: stateIn),
      ]

      let input = try MLDictionaryFeatureProvider(dictionary: features)
      let output = try loaded.model.prediction(from: input)

      guard let label = output.featureValue(for: Self.labelOutputName)?.stringValue else {
        Self.logger.error("Model \(modelName) produced no '\(Self.labelOutputName)' output.")
        return nil
      }
      let rawProbability = output.featureValue(for: Self.probabilityOutputName)?
        .dictionaryValue[label]
      let probability: Double
      if let value = rawProbability as? Double {
        probability = value
      } else if let value = rawProbability {
        probability = value.doubleValue
      } else {
        probability = 0
      }

      if probability > configuration.probabilityThreshold {
        return Prediction(
          mode: mode, label: label, probability: probability, modelName: modelName)
      }
      return nil
    } catch {
      Self.logger.error("Prediction with model \(modelName) failed: \(error.localizedDescription)")
      return nil
    }
  }

  private func model(for mode: PredictionMode) -> (name: String, model: LoadedModel)? {
    let modelName =
      configuration.modelResourceNameByModeID[mode.id]
      ?? configuration.modelResourceNameByModeID.values.first
    guard let modelName else {
      Self.logger.error("No model resource configured for mode '\(mode.id)'.")
      return nil
    }

    if let cached = cachedModels[modelName] {
      return (modelName, cached)
    }

    guard
      let modelUrl = configuration.modelBundle.url(
        forResource: modelName, withExtension: "mlmodelc")
    else {
      Self.logger.error("Model resource '\(modelName).mlmodelc' not found in bundle.")
      return nil
    }

    let model: MLModel
    do {
      model = try MLModel(contentsOf: modelUrl)
    } catch {
      Self.logger.error("Model '\(modelName)' failed to load: \(error.localizedDescription)")
      return nil
    }

    guard let loaded = validate(model: model, name: modelName) else { return nil }
    cachedModels[modelName] = loaded
    return (modelName, loaded)
  }

  /// Checks the model's feature interface up front and derives the recurrent
  /// state shape from the model description instead of hardcoding it — a
  /// retrained model with a different interface fails loudly, not silently.
  private func validate(model: MLModel, name: String) -> LoadedModel? {
    let inputs = model.modelDescription.inputDescriptionsByName
    let missing = Self.sensorFeatureNames.filter { inputs[$0] == nil }
    guard missing.isEmpty else {
      Self.logger.error(
        "Model '\(name)' is missing expected inputs: \(missing.joined(separator: ", ")).")
      return nil
    }
    guard model.modelDescription.outputDescriptionsByName[Self.labelOutputName] != nil else {
      Self.logger.error("Model '\(name)' has no '\(Self.labelOutputName)' output.")
      return nil
    }

    let stateShape =
      inputs[Self.stateFeatureName]?.multiArrayConstraint?.shape ?? Self.defaultStateShape
    return LoadedModel(model: model, stateShape: stateShape)
  }

  private func makeMultiArray(_ values: [Double]) throws -> MLMultiArray {
    let array = try MLMultiArray(shape: [NSNumber(value: values.count)], dataType: .double)
    for (index, value) in values.enumerated() {
      array[index] = NSNumber(value: value)
    }
    return array
  }
}
