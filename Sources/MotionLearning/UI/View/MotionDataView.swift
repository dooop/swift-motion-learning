//
//  MotionDataView.swift
//  swift-motion-learning
//
//  Created by Dominic Opitz on 03.04.23.
//

import Charts
import SwiftUI

struct MotionDataView: View {
  @State var motionData: MotionData

  var body: some View {
    let sensorData = motionData.formatTimestamps()

    List {
      VStack(alignment: .leading) {
        Text("Acceleration").font(.footnote).bold()
        Chart(sensorData) { data in
          LineMark(
            x: .value("Timestamp", data.timestamp),
            y: .value("Acceleration X", data.accelerationX),
            series: .value("Acceleration", "X")
          )
          .foregroundStyle(by: .value("Acceleration", "X"))
          LineMark(
            x: .value("Timestamp", data.timestamp),
            y: .value("Acceleration Y", data.accelerationY),
            series: .value("Acceleration", "Y")
          )
          .foregroundStyle(by: .value("Acceleration", "Y"))
          LineMark(
            x: .value("Timestamp", data.timestamp),
            y: .value("Acceleration Z", data.accelerationZ),
            series: .value("Acceleration", "Z")
          )
          .foregroundStyle(by: .value("Acceleration", "Z"))
        }.frame(height: 200)
      }

      VStack(alignment: .leading) {
        Text("Rotation").font(.footnote).bold()
        Chart(sensorData) { data in
          LineMark(
            x: .value("Timestamp", data.timestamp),
            y: .value("Rotation X", data.rotationX),
            series: .value("Rotation", "X")
          )
          .foregroundStyle(by: .value("Rotation", "X"))
          LineMark(
            x: .value("Timestamp", data.timestamp),
            y: .value("Rotation Y", data.rotationY),
            series: .value("Rotation", "Y")
          )
          .foregroundStyle(by: .value("Rotation", "Y"))
          LineMark(
            x: .value("Timestamp", data.timestamp),
            y: .value("Rotation Z", data.rotationZ),
            series: .value("Rotation", "Z")
          )
          .foregroundStyle(by: .value("Rotation", "Z"))
        }.frame(height: 200)
      }

      ForEach(sensorData, id: \.self) { data in
        VStack(alignment: .leading) {
          Text("Index: \(sensorData.firstIndex(where: {$0.id == data.id}) ?? -1)")
          Text("Timestamp: \(data.timestamp)")
          Text("Acceleration X: \(data.accelerationX)")
          Text("Acceleration Y: \(data.accelerationY)")
          Text("Acceleration Z: \(data.accelerationZ)")
          Text("Rotation X: \(data.rotationX)")
          Text("Rotation Y: \(data.rotationY)")
          Text("Rotation Z: \(data.rotationZ)")
        }.font(.footnote)
      }
    }
    .navigationTitle(
      "Label \(motionData.label ?? "missing") - \(motionData.timestamp.formatted(date: .omitted, time: .standard))"
    )
    .navigationBarTitleDisplayMode(.inline)
  }
}

struct MotionDataView_Previews: PreviewProvider {
  static var previews: some View {
    let data = MotionData(label: "-1", device: "watch", timestamp: Date(), data: [])
    MotionDataView(motionData: data)
  }
}
