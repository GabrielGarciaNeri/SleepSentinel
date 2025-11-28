import SwiftUI

struct RecommendationsView: View {
    @EnvironmentObject var vm: SleepVM

    private func metrics(for slice: ArraySlice<SleepNight>) -> WeeklyMetrics? {
        let arr = Array(slice)
        guard !arr.isEmpty else { return nil }
        return WeeklyMetrics(nights: arr)
    }

    /// Current 7 days vs previous 7 days for celebration message.
    private func currentAndPrevious() -> (WeeklyMetrics, WeeklyMetrics?)? {
        let sorted = vm.nights.sorted { $0.date > $1.date }
        guard !sorted.isEmpty else { return nil }
        let currentSlice = sorted.prefix(7)
        guard let current = metrics(for: currentSlice) else { return nil }
        let prevSlice = sorted.dropFirst(7).prefix(7)
        let previous = metrics(for: prevSlice)
        return (current, previous)
    }

    private func rules(from current: WeeklyMetrics) -> [String] {
        var msgs: [String] = []

        if let reg = current.regularityPercent, reg < 0.70 {
            msgs.append("Aim for more consistent bed and wake times to improve your regularity.")
        }

        if let avgDur = current.averageDuration, avgDur < 7 * 3600 {
            msgs.append("You may need more rest—your average sleep duration is under 7 hours.")
        }

        if let sj = current.socialJetlagHours, sj > 1.5 {
            msgs.append("Weekend shifts are affecting your rhythm. Try to align weekday and weekend schedules.")
        }

        if msgs.isEmpty {
            msgs.append("Your sleep patterns look reasonably balanced. Keep up the consistent habits!")
        }

        return msgs
    }

    private func celebrationMessage(current: WeeklyMetrics, previous: WeeklyMetrics?) -> String? {
        guard let previous else { return nil }
        var improvements: [String] = []

        if
            let curReg = current.regularityPercent,
            let prevReg = previous.regularityPercent,
            curReg > prevReg
        {
            improvements.append("Your regularity improved from \(Int(prevReg * 100))% to \(Int(curReg * 100))%. Nice job keeping a steadier schedule!")
        }

        if
            let curDur = current.averageDuration,
            let prevDur = previous.averageDuration,
            curDur > prevDur
        {
            let diff = (curDur - prevDur) / 60
            if diff >= 10 {
                improvements.append(String(format: "You’re averaging about %.0f more minutes of sleep than last week. 🎉", diff))
            }
        }

        return improvements.first
    }

    var body: some View {
        Group {
            if vm.nights.isEmpty {
                ContentUnavailableView("No data", systemImage: "bed.double", description: Text("Load data to see personalized recommendations."))
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Recommendations")
                            .font(.title2.bold())

                        if let (current, previous) = currentAndPrevious() {
                            if let celebration = celebrationMessage(current: current, previous: previous) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("🎉 Progress")
                                        .font(.headline)
                                    Text(celebration)
                                        .font(.body)
                                }
                                .padding()
                                .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }

                            let msgs = rules(from: current)
                            VStack(alignment: .leading, spacing: 12) {
                                ForEach(msgs.indices, id: \.self) { idx in
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: "lightbulb")
                                            .padding(.top, 2)
                                        Text(msgs[idx])
                                    }
                                }
                            }
                        } else {
                            Text("Not enough history to compare weeks yet, but keep logging sleep and check back soon.")
                                .font(.body)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Recommendations")
    }
}


