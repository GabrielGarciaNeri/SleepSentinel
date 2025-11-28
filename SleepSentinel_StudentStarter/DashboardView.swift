import SwiftUI

// MARK: - Weekly Metrics Helper

struct WeeklyMetrics {
    let nights: [SleepNight]

    var averageDuration: TimeInterval? {
        let vals = nights.compactMap { $0.asleep }
        guard !vals.isEmpty else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    var averageMidpoint: Date? {
        let mids = nights.compactMap { $0.midpoint }
        guard !mids.isEmpty else { return nil }
        let sum = mids.reduce(0.0) { $0 + $1.timeIntervalSinceReferenceDate }
        return Date(timeIntervalSinceReferenceDate: sum / Double(mids.count))
    }

    /// Difference between weekday vs weekend average midpoint
    var socialJetlagHours: Double? {
        guard !nights.isEmpty else { return nil }
        let cal = Calendar.current

        let weekdayMids = nights.compactMap { night -> Double? in
            guard let mid = night.midpoint else { return nil }
            let wd = cal.component(.weekday, from: night.date)
            // 1 = Sunday, 7 = Saturday → weekday if 2...6
            return (2...6).contains(wd) ? mid.timeIntervalSinceReferenceDate : nil
        }

        let weekendMids = nights.compactMap { night -> Double? in
            guard let mid = night.midpoint else { return nil }
            let wd = cal.component(.weekday, from: night.date)
            return (wd == 1 || wd == 7) ? mid.timeIntervalSinceReferenceDate : nil
        }

        guard
            !weekdayMids.isEmpty,
            !weekendMids.isEmpty
        else { return nil }

        let weekdayAvg = weekdayMids.reduce(0,+) / Double(weekdayMids.count)
        let weekendAvg = weekendMids.reduce(0,+) / Double(weekendMids.count)

        return abs(weekendAvg - weekdayAvg) / 3600.0
    }

    /// Percent of nights where midpoint is within ±45 minutes of the weekly average midpoint
    var regularityPercent: Double? {
        guard let avg = averageMidpoint else { return nil }
        let mids = nights.compactMap { $0.midpoint }
        guard !mids.isEmpty else { return nil }

        let window: TimeInterval = 45 * 60 // 45 min

        let within = mids.filter {
            abs($0.timeIntervalSinceReferenceDate - avg.timeIntervalSinceReferenceDate) <= window
        }.count

        return Double(within) / Double(mids.count)
    }

    /// Best = longest asleep duration
    var bestNight: SleepNight? {
        nights.max { ($0.asleep ?? 0) < ($1.asleep ?? 0) }
    }

    /// Worst = shortest asleep duration 
    var worstNight: SleepNight? {
        let valid = nights.filter { ($0.asleep ?? 0) > 0 }
        return valid.min { ($0.asleep ?? 0) < ($1.asleep ?? 0) }
    }

    // MARK: - Helpers

    static func last7(from nights: [SleepNight]) -> WeeklyMetrics? {
        guard !nights.isEmpty else { return nil }
        let sorted = nights.sorted { $0.date > $1.date }
        let slice = Array(sorted.prefix(7))
        guard !slice.isEmpty else { return nil }
        return WeeklyMetrics(nights: slice)
    }
}

// MARK: - Dashboard Overview

struct DashboardView: View {
    @EnvironmentObject var vm: SleepVM

    private func weeklyMetrics() -> WeeklyMetrics? {
        WeeklyMetrics.last7(from: vm.nights)
    }

    private func hoursString(_ seconds: TimeInterval?) -> String {
        guard let seconds, seconds > 0 else { return "—" }
        let hours = seconds / 3600
        return String(format: "%.1f h", hours)
    }

    private func timeString(_ date: Date?) -> String {
        guard let date else { return "—" }
        let df = DateFormatter()
        df.timeStyle = .short
        df.dateStyle = .none
        return df.string(from: date)
    }

    private func dateString(_ date: Date?) -> String {
        guard let date else { return "—" }
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df.string(from: date)
    }

    var body: some View {
        NavigationStack {
            Group {
                if vm.nights.isEmpty {
                    ContentUnavailableView {
                        Label("No sleep data yet", systemImage: "bed.double")
                    } description: {
                        Text("Connect Health data or load demo data to see your Sleep Insights Dashboard.")
                    } actions: {
                        VStack {
                            if !vm.hkAuthorized {
                                Button {
                                    vm.requestHKAuth()
                                } label: {
                                    Label("Request Health Access", systemImage: "heart.text.square")
                                }
                                .buttonStyle(.borderedProminent)
                            }

                            Button {
                                Task { await vm.loadDemoData() }
                            } label: {
                                Label("Load Demo Data", systemImage: "play.circle")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            if let metrics = weeklyMetrics() {
                                summaryCard(metrics: metrics)
                                highlightsCard(metrics: metrics)
                            }

                            NavigationLink {
                                ChartsView()
                                    .environmentObject(vm)
                            } label: {
                                dashboardLinkLabel(
                                    title: "Charts",
                                    subtitle: "View nightly duration and midpoint trends.",
                                    systemImage: "chart.xyaxis.line"
                                )
                            }

                            NavigationLink {
                                ConsistencyView()
                                    .environmentObject(vm)
                            } label: {
                                dashboardLinkLabel(
                                    title: "Consistency Analyzer",
                                    subtitle: "See schedule stability and regularity.",
                                    systemImage: "waveform.path.ecg"
                                )
                            }

                            NavigationLink {
                                RecommendationsView()
                                    .environmentObject(vm)
                            } label: {
                                dashboardLinkLabel(
                                    title: "Recommendations",
                                    subtitle: "Personalized coaching based on your data.",
                                    systemImage: "lightbulb"
                                )
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Sleep Insights")
        }
    }

    // MARK: - Cards

    @ViewBuilder
    private func summaryCard(metrics: WeeklyMetrics) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Last 7 Days Summary")
                .font(.headline)

            HStack {
                VStack(alignment: .leading) {
                    Text("Avg Duration")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(hoursString(metrics.averageDuration))
                        .font(.title3.weight(.medium))
                }

                Spacer()

                VStack(alignment: .leading) {
                    Text("Avg Midpoint")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(timeString(metrics.averageMidpoint))
                        .font(.title3.weight(.medium))
                }
            }

            HStack {
                VStack(alignment: .leading) {
                    Text("Social Jetlag")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let sj = metrics.socialJetlagHours {
                        Text(String(format: "%.1f h", sj))
                            .font(.body.weight(.medium))
                    } else {
                        Text("—")
                            .font(.body)
                    }
                }

                Spacer()

                VStack(alignment: .leading) {
                    Text("Regularity")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let reg = metrics.regularityPercent {
                        let pct = Int((reg * 100).rounded())
                        Text("\(pct)%")
                            .font(.body.weight(.medium))
                    } else {
                        Text("—")
                            .font(.body)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func highlightsCard(metrics: WeeklyMetrics) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Highlights")
                .font(.headline)

            if let best = metrics.bestNight {
                HStack(spacing: 8) {
                    Text("🌙 Best Night")
                    Spacer()
                    Text(dateString(best.date))
                        .foregroundStyle(.secondary)
                }
                Text("Slept \(hoursString(best.asleep))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let worst = metrics.worstNight {
                Divider()
                HStack(spacing: 8) {
                    Text("😴 Tough Night")
                    Spacer()
                    Text(dateString(worst.date))
                        .foregroundStyle(.secondary)
                }
                Text("Slept \(hoursString(worst.asleep))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func dashboardLinkLabel(title: String, subtitle: String, systemImage: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

