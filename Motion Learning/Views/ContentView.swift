import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = MotionViewModel()

    var body: some View {
        VStack {
            Text("Motion Learning")
                .font(.largeTitle)
            Button("Add Sample Record") {
                viewModel.addRecord(type: "Sample")
            }
            List(viewModel.records, id: \.date) { record in
                Text(record.type)
            }
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
