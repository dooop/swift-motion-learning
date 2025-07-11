import Foundation
import OSLog
import SwiftData

@Observable
final class MotionViewModel {
    private let logger = Logger(subsystem: "com.example.MotionLearning", category: "Motion")
    @Published var records: [MotionRecord] = []

    func addRecord(type: String) {
        let record = MotionRecord(date: .now, type: type)
        records.append(record)
        logger.log("Recorded motion: \(type)")
    }
}
