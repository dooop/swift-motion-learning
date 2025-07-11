import Foundation
import CoreML

final class MotionClassifier {
    private let model: MLModel

    init() {
        let config = MLModelConfiguration()
        // Placeholder model loading. Replace with actual compiled model name
        self.model = try! MLModel(contentsOf: URL(fileURLWithPath: ""), configuration: config)
    }

    func prediction(from inputs: [Double]) throws -> MotionType? {
        let inputArray = try MLMultiArray(shape: [NSNumber(value: inputs.count)], dataType: .double)
        for (index, value) in inputs.enumerated() {
            inputArray[index] = NSNumber(value: value)
        }
        let out = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["input" : inputArray]))
        guard let result = out.featureValue(for: "output")?.multiArrayValue else { return nil }
        // Map result to MotionType by highest value
        let floats = (0..<result.count).map { result[$0].doubleValue }
        let index = floats.enumerated().max(by: { $0.element < $1.element })?.offset
        return index.flatMap { MotionType.all[$0] }
    }
}
