//
//  ExportMotionCSVUseCaseTests.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 05.07.26.
//

import Foundation
import Motion
import Testing

@testable import MotionLearning

@Suite("Session CSV export")
struct ExportMotionCSVUseCaseTests {

  private func makeMotion() -> Motion {
    let samples = (0..<3).map { index in
      MotionSensorData(
        id: UUID(), timestamp: Double(index) * 0.02,
        accelerationX: 1, accelerationY: 2, accelerationZ: 3,
        rotationX: 4, rotationY: 5, rotationZ: 6)
    }
    let human = MotionData(
      label: "1", labelSource: .human, device: "phone",
      timestamp: Date(timeIntervalSince1970: 0), data: samples)
    let predicted = MotionData(
      label: "0", labelSource: .predicted(model: "RideClassifier", probability: 0.9),
      device: "phone", timestamp: Date(timeIntervalSince1970: 1), data: samples)
    return Motion(
      id: UUID(), timestamp: Date(timeIntervalSince1970: 0),
      title: "My Session!", data: [human, predicted])
  }

  @Test("one file per session with a sample row per sensor reading")
  func rowLayout() {
    let csv = ExportMotionCSVUseCase(motion: makeMotion()).makeCSV()
    let lines = csv.split(separator: "\n")

    // 1 header + 2 windows x 3 samples
    #expect(lines.count == 7)
    #expect(lines[0] == Substring(ExportMotionCSVUseCase.header))
  }

  @Test("rows carry label and provenance columns")
  func labelColumns() {
    let csv = ExportMotionCSVUseCase(motion: makeMotion()).makeCSV()
    let lines = csv.split(separator: "\n").map(String.init)

    let humanRow = lines[1].split(separator: ",", omittingEmptySubsequences: false)
    #expect(humanRow[3] == "1")
    #expect(humanRow[4] == "human")
    #expect(humanRow[5] == "")

    let predictedRow = lines[4].split(separator: ",", omittingEmptySubsequences: false)
    #expect(predictedRow[3] == "0")
    #expect(predictedRow[4] == "predicted")
    #expect(predictedRow[5] == "0.9")
    #expect(predictedRow[6] == "RideClassifier")
  }

  @Test("file name is sanitized and colon-free")
  func fileName() {
    let name = ExportMotionCSVUseCase(motion: makeMotion()).fileName
    #expect(!name.contains(":"))
    #expect(!name.contains("!"))
    #expect(name.hasSuffix(".csv"))
    #expect(name.hasPrefix("My-Session"))
  }

  @Test("export writes a readable file")
  func writesFile() async throws {
    let url = try await ExportMotionCSVUseCase(motion: makeMotion()).execute()
    defer { try? FileManager.default.removeItem(at: url) }
    let contents = try String(contentsOf: url, encoding: .utf8)
    #expect(contents.hasPrefix("window_index,"))
  }
}
