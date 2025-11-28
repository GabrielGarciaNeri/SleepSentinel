import SwiftUI

private func stdDev(_ values: [Double]) -> Double? {
    guard values.count > 1 else { return nil }
    let mean = values.reduce(0,+) / Double(values.count)
    let variance = values.reduce(0) { $0 + pow($1 - mean, 2) } / Double(values.count)
    return sqrt(variance)
}

struct ConsistencyView: View {
    @EnvironmentObject var vm: SleepVM

    private var metrics: WeeklyMetrics? {
        WeeklyMetrics.last7(from: vm.nights)
    }

    private var midpointStdDevMinutes: Double? {
        guard let metrics else { return nil }
        let mids = metrics.nights.compactMap { $0.midpoint?.timeIntervalSinceReferenceDate }
        guard let sd = stdDev(mids) else { return nil }
        return sd / 60.0
    }

    private func summaryText() -> String {
        guard let sd = midpointStdDevMinutes else {
            return "Not enough midpoint data to assess your consistency yet."
        }

        switch sd {
        case ..<25:
            return "Your sleep schedule is very consistent (±\(Int(sd)) min on average)."
        case ..<60:
            return "Your schedule is somewhat consistent (±\(Int(sd)) min). Small tweaks could help even more."
        default:
            return "Your sleep timing varies quite a bit (±\(Int(sd)) min). Try to keep similar bed and wake times, even on weekends."
        }
    }

    private func regularityPercent() -> Int? {
        guard let reg = metrics?.regularityPercent else { return nil }
        return Int((reg * 100).rounded())
    }

    private func nightsMeetingTarget() -> Int? {
        guard let metrics = metrics, let avg = metrics.averageMidpoint else { return nil }
        let window: TimeInterval = 45 * 60
        let mids = metrics.nights.compactMap { $0.midpoint }
        guard !mids.isEmpty else { return nil }
        let count = mids.filter {
            abs($0.timeIntervalSinceReferenceDate - avg.timeIntervalSinceReferenceDate) <= window
        }.count
        return count
    }

    var body: some View {
        Group {
            if vm.nights.isEmpty {
                ContentUnavailableView(
                    "No data",
                    systemImage: "bed.double.fill",
                    description: Text("Load data to analyze your consistency.")
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Consistency Analyzer")
                            .font(.title2.bold())

                        if let sd = midpointStdDevMinutes {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Midpoint Variability")
                                    .font(.headline)
                                Text("Rolling 7-day standard deviation of sleep midpoint.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(String(format: "±%.0f minutes", sd))
                                    .font(.title3.weight(.medium))
                            }
                        }

                        if let reg = regularityPercent() {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Regularity")
                                    .font(.headline)
                                Text("Percentage of nights with midpoint within ±45 minutes of your weekly average.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("\(reg)%")
                                    .font(.title3.weight(.medium))
                            }
                        }

                        if let hits = nightsMeetingTarget(), let metrics {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Nights Meeting Target")
                                    .font(.headline)
                                Text("Out of \(metrics.nights.count) nights, \(hits) landed inside your target window.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Divider()

                        Text(summaryText())
                            .font(.body)
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Consistency")
    }
}

