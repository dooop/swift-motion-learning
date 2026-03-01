//
//  SensorRecorder.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 08.04.23.
//

import Foundation

#if os(iOS) || os(watchOS)
  import CoreMotion

  class SensorRecorder {
    private let recorder = CMSensorRecorder()
    private let userDefaults = UserDefaults.standard
    private let startDateKey = "SensorRecorder.startDate"
    private let endDateKey = "SensorRecorder.endDate"

    @Published private(set) var recording = false
    @Published private(set) var data: [CMAccelerometerData] = []

    init() {
      let now = Date()
      if let startDate = userDefaults.object(forKey: startDateKey) as? Date,
        let endDate = userDefaults.object(forKey: endDateKey) as? Date,
        startDate <= now,
        endDate >= now
      {
        recording = true
      } else {
        fetchRecording()
      }
    }

    func startRecording(duration: TimeInterval) {
      guard CMSensorRecorder.isAccelerometerRecordingAvailable() else {
        return
      }

      let startDate = Date()
      let endDate = startDate.addingTimeInterval(duration)

      recorder.recordAccelerometer(forDuration: duration)
      userDefaults.set(startDate, forKey: startDateKey)
      userDefaults.set(endDate, forKey: endDateKey)
      recording = true
    }

    func stopRecording() {
      userDefaults.set(Date(), forKey: endDateKey)
      recording = false
      fetchRecording()
    }

    func resetRecording() {
      userDefaults.set(nil, forKey: startDateKey)
      userDefaults.set(nil, forKey: endDateKey)
      recording = false
    }

    func fetchRecording() {
      var data: [CMAccelerometerData] = []
      guard let startDate = userDefaults.object(forKey: startDateKey) as? Date,
        let endDate = userDefaults.object(forKey: endDateKey) as? Date,
        let recorderData = recorder.accelerometerData(from: startDate, to: endDate)
      else {
        return
      }

      var iterator = NSFastEnumerationIterator(recorderData)
      while let accelerometerData = iterator.next() as? CMAccelerometerData {
        data.append(accelerometerData)
      }

      self.data = data
    }
  }
#else
  class SensorRecorder {
    @Published private(set) var recording = false

    init() {
    }

    func startRecording(duration: TimeInterval) {
    }

    func stopRecording() {
    }

    func resetRecording() {
    }

    func fetchRecording() {
    }
  }
#endif
