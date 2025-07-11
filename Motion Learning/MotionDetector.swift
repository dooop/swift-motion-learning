//
//  MotionRecognizer.swift
//  Motion Learning
//
//  Created by Dominic Opitz on 21.09.16.
//  Copyright © 2016 Razorfish GmbH. All rights reserved.
//

import Foundation
import CoreMotion
import CoreML

class MotionDetector {
    
    static let shared = MotionDetector()
    
    private let classifier = MotionClassifier()
    func analyze(inputs: [Double]) -> MotionType? {
        return try? classifier.prediction(from: inputs)
    }
    
    func detect(inputs: [Double]) -> MotionType? {
        analyze(inputs: inputs)
    }
    
    func inputs(for sequence: [CMDeviceMotion]) -> [Double] {
        var inputs = [Double]()
        
        let accelerationX  = sequence.map { $0.userAcceleration.x }
        let accelerationY  = sequence.map { $0.userAcceleration.y }
        let accelerationZ  = sequence.map { $0.userAcceleration.z }
        
        inputs.append(Calculator.average(of: accelerationX))
        inputs.append(Calculator.average(of: accelerationY))
        inputs.append(Calculator.average(of: accelerationZ))
        inputs.append(Calculator.standardDeviation(of: accelerationX))
        inputs.append(Calculator.standardDeviation(of: accelerationY))
        inputs.append(Calculator.standardDeviation(of: accelerationZ))
        inputs.append(Calculator.energy(of: accelerationX))
        inputs.append(Calculator.energy(of: accelerationY))
        inputs.append(Calculator.energy(of: accelerationZ))
        
        return inputs
    }
}
