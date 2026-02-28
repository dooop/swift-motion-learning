//
//  SaveMotionDataCSVUseCase.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 02.04.23.
//

import Foundation
import MotionRecorder

struct SaveMotionDataCSVUseCase {
  let motionData: MotionData

  func execute() -> URL? {
    let fileName =
      "\(motionData.device)_\(motionData.label ?? "Unlabeled")_\(motionData.timestamp.formatted(.iso8601)).csv"
    let fileURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(fileName)
    var csvText = "AccelerationX,AccelerationY,AccelerationZ,RotationX,RotationY,RotationZ\n"

    for data in motionData.formatTimestamps() {
      let line =
        "\(data.accelerationX),\(data.accelerationY),\(data.accelerationZ),\(data.rotationX),\(data.rotationY),\(data.rotationZ)\n"
      csvText.append(line)
    }

    do {
      try csvText.write(to: fileURL, atomically: true, encoding: .utf8)
      print("Successfully saved to \(fileURL.path)")
      return fileURL
    } catch {
      print("Failed to create file: \(error.localizedDescription)")
      return nil
    }
  }
}
