import SwiftUI

struct DataPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Data & Privacy")
                    .font(.largeTitle.bold())

                Text("All of your sleep data stays on this device. SleepSentinel only reads Sleep Analysis from the Health app to compute durations, midpoints, and regularity.")
                    .font(.body)

                Text("We do not upload, sync, or share your Health data. Exporting a CSV is always a manual, user-initiated action using the system share sheet.")
                    .font(.body)

                Text("You can reset all locally stored data at any time from Settings → Reset All Data. Your underlying Health data in the Health app is never modified.")
                    .font(.body)
            }
            .padding()
        }
        .navigationTitle("Data Policy")
    }
}


