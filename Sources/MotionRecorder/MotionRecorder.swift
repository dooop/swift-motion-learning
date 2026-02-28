//
//  MotionRecorder.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 29.03.23.
//

import CoreLocation
import CoreMotion

public protocol MotionRecorderDelegate: AnyObject {
  func motionDataRecorded(_ data: [CMDeviceMotion])
}

public class MotionRecorder: ObservableObject {

  //    private var background: CLBackgroundActivitySession?
  //    private let manager = CLLocationManager()

  private let motionManager = CMMotionManager()
  private let queue = OperationQueue()
  private let frequency = 0.02  // 50 Hz sample interval
  public static let windowDurationSeconds: Double = 1.0  // window length; was 2.0s
  private lazy var chunkSize: Int = {
    max(1, Int(round(MotionRecorder.windowDurationSeconds / frequency)))  // e.g., 1.0s / 0.02s = 50 samples
  }()
  private var data: [CMDeviceMotion] = []
  //private var locations: [CLLocation] = []

  weak var delegate: MotionRecorderDelegate?
  @Published private(set) public var recording = false

  public init(_ delegate: MotionRecorderDelegate) {
    self.delegate = delegate
  }

  public func start() {
    guard motionManager.isDeviceMotionAvailable,
      !motionManager.isDeviceMotionActive,
      !recording
    else { return }

    recording = true
    data.removeAll()
    motionManager.deviceMotionUpdateInterval = frequency
    motionManager.startDeviceMotionUpdates(to: queue) { (motion, error) in
      if let error = error {
        print(error)
      }
      guard let motion else { return }
      self.data.append(motion)
      if self.data.count == self.chunkSize {
        self.delegate?.motionDataRecorded(self.data)
        self.data.removeAll()
      }
    }

    //startLocationUpdates()

    #if os(iOS)
      Task { @MainActor in
        BackgroundManager.shared.startBackground()
      }
    #endif
  }

  public func stop() {
    guard recording else { return }
    motionManager.stopDeviceMotionUpdates()
    recording = false
    //stopLocationUpdates()

    #if os(iOS)
      Task { @MainActor in
        BackgroundManager.shared.stopBackground()
      }
    #endif
  }

  //    private func startLocationUpdates() {
  //        guard manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus != .authorizedAlways else {
  //            manager.requestWhenInUseAuthorization()
  //            return
  //        }
  //
  //        background?.invalidate()
  //        background = CLBackgroundActivitySession()
  //        locations.removeAll()
  //
  //        print("Starting location updates")
  //        Task() {
  //            do {
  //                let updates = CLLocationUpdate.liveUpdates()
  //                for try await update in updates {
  //                    if !self.recording { break }  // End location updates by breaking out of the loop.
  //                    if let loc = update.location, !update.isStationary {
  //                        self.locations.append(loc)
  //                        //self.isStationary = update.isStationary
  //                        //self.count += 1
  //                        print("Location \(locations.count): \(loc)")
  //                    }
  //                }
  //            } catch {
  //                print("Could not start location updates")
  //            }
  //            return
  //        }
  //    }
  //
  //    private func stopLocationUpdates() {
  //        print("Stopping location updates")
  //        background?.invalidate()
  //    }
}
