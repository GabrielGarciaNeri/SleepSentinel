import SwiftUI
import Charts

struct ChartsView: View {
    @EnvironmentObject var vm: SleepVM

    private var last30: [SleepNight] {
        let sorted = vm.nights.sorted { $0.date < $1.date }
        return Array(sorted.suffix(30))
    }

    private func hours(_ seconds: TimeInterval?) -> Double {
        guard let seconds else { return 0 }
        return seconds / 3600.0
    }

    private func midpointHourOfDay(_ date: Date?) -> Double? {
        guard let date else { return nil }
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hour = Double(comps.hour ?? 0)
        let minute = Double(comps.minute ?? 0)
        return hour + minute / 60.0
    }

    var body: some View {
        Group {
            if vm.nights.isEmpty {
                ContentUnavailableView("No data", systemImage: "bed.double", description: Text("Load demo data or enable Health access to see charts."))
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Duration & Midpoint")
                            .font(.title2.bold())

                        Chart {
                            ForEach(last30) { night in
                                BarMark(
                                    x: .value("Date", night.date, unit: .day),
                                    y: .value("Asleep (h)", hours(night.asleep))
                                )

                                if let midHour = midpointHourOfDay(night.midpoint) {
                                    LineMark(
                                        x: .value("Date", night.date, unit: .day),
                                        y: .value("Midpoint (h)", midHour)
                                    )
                                    .symbol(.circle)
                                }
                            }
                        }
                        .chartYAxisLabel("Hours")
                        .frame(height: 260)

                        Text("Tip: Tap and drag across the chart to see tooltips with nightly values.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Charts")
    }
}


