import SwiftUI

// =============================================================
// STUDENT TODO FILE — Views.swift
// -------------------------------------------------------------
// Implement the SwiftUI views below to complete the assignment.
// Leave the types and names intact so the app wires correctly.
// Provide accessible UI where possible (VoiceOver labels).
// =============================================================

struct OnboardingView: View {
    @EnvironmentObject var vm: SleepVM

    // Simple formatters for the explainer text (no need to reuse elsewhere)
    private static let bedtimeComponents = DateComponents(hour: 23, minute: 0)
    private static let wakeComponents = DateComponents(hour: 7, minute: 0)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("SleepSentinel")
                        .font(.largeTitle.bold())

                    Text("Track your nightly sleep from the Health app and export it as CSV for your own analysis.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Label {
                        Text("What data is used?")
                            .font(.headline)
                    } icon: {
                        Image(systemName: "bed.double.fill")
                    }

                    Text("""
                    • Sleep Analysis only (time in bed and time asleep).
                    • No workouts, heart rate, or other Health data.
                    """)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Label {
                        Text("Where does my data live?")
                            .font(.headline)
                    } icon: {
                        Image(systemName: "lock.shield")
                    }

                    Text("""
                    • All sleep data stays on this device.
                    • The app only reads from HealthKit; it doesn’t upload anything.
                    • CSV export is completely user-initiated.
                    """)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Label {
                        Text("Recommended schedule")
                            .font(.headline)
                    } icon: {
                        Image(systemName: "clock")
                    }

                    Text("""
                    Example target schedule:
                    • Bedtime: 11:00 PM
                    • Wake: 7:00 AM
                    You can use Trends & Timeline to see how close you are to your goals.
                    """)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }

                VStack(spacing: 12) {
                    Button {
                        vm.requestHKAuth()
                    } label: {
                        Label("Request Health Access", systemImage: "heart.text.square")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .accessibilityLabel("Request access to your Sleep Analysis data in the Health app")

                    Button {
                        Task { await vm.loadDemoData() }
                    } label: {
                        Label("Load Demo Data (Simulator)", systemImage: "play.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Load example sleep data, useful on the Simulator")

                    Text("On Simulator, HealthKit isn’t available—use demo data to explore the app.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
                .padding(.top, 8)
            }
            .padding()
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Main Tab Shell

struct MainView: View {
    @EnvironmentObject var vm: SleepVM

    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2")
                }

            TrendsView()
                .tabItem {
                    Label("Trends", systemImage: "chart.bar.xaxis")
                }

            TimelineView()
                .tabItem {
                    Label("Timeline", systemImage: "clock.arrow.circlepath")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}



// MARK: - Trends

struct TrendsView: View {
    @EnvironmentObject var vm: SleepVM

    // Formatters
    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df
    }()

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .none
        df.timeStyle = .short
        return df
    }()

    var body: some View {
        Group {
            if vm.nights.isEmpty {
                ContentUnavailableView {
                    Label("No sleep data yet", systemImage: "bed.double")
                } description: {
                    Text("Connect to Health or load demo data to see your sleep trends over time.")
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
                List {
                    Section("Recent nights") {
                        ForEach(vm.nights) { night in
                            TrendsRowView(night: night)
                        }
                    }
                }
            }
        }
        .navigationTitle("Trends")
    }

    // MARK: - Helpers

    static func dateString(for date: Date) -> String {
        dateFormatter.string(from: date)
    }

    static func timeString(for date: Date) -> String {
        timeFormatter.string(from: date)
    }

    static func hoursString(from duration: TimeInterval?) -> String {
        guard let duration = duration, duration > 0 else { return "—" }
        let hours = duration / 3600
        return String(format: "%.1f h", hours)
    }

    static func efficiencyPercentString(from efficiency: Double?) -> String {
        guard let efficiency = efficiency else { return "—" }
        let pct = efficiency * 100
        return String(format: "%.0f%%", pct)
    }

    static func accessibilitySummary(for night: SleepNight) -> String {
        let dateText = dateString(for: night.date)
        let asleepText = hoursString(from: night.asleep)
        let effText = efficiencyPercentString(from: night.efficiency)
        var parts = ["\(dateText)", "Asleep \(asleepText)", "Efficiency \(effText)"]

        if let midpoint = night.midpoint {
            parts.append("Midpoint at \(timeString(for: midpoint))")
        }
        return parts.joined(separator: ", ")
    }
}

private struct TrendsRowView: View {
    let night: SleepNight

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(TrendsView.dateString(for: night.date))
                    .font(.headline)
                Spacer()
                Text(TrendsView.hoursString(from: night.asleep))
                    .font(.headline)
            }

            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Image(systemName: "gauge")
                    Text("Eff:")
                    Text(TrendsView.efficiencyPercentString(from: night.efficiency))
                }
                .font(.caption)

                if let midpoint = night.midpoint {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                        Text("Mid:")
                        Text(TrendsView.timeString(for: midpoint))
                    }
                    .font(.caption)
                }
            }
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TrendsView.accessibilitySummary(for: night))
    }
}

// MARK: - Timeline

struct TimelineView: View {
    @EnvironmentObject var vm: SleepVM

    var body: some View {
        Group {
            if vm.nights.isEmpty {
                ContentUnavailableView {
                    Label("No sleep data yet", systemImage: "bed.double")
                } description: {
                    Text("Once you have a few nights recorded, you’ll see in-bed and asleep duration bars here.")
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
                let maxInBed = vm.nights.compactMap { $0.inBed }.max() ?? 0

                List {
                    Section("Nightly durations") {
                        ForEach(vm.nights) { night in
                            TimelineRowView(night: night, maxInBed: maxInBed)
                        }
                    }
                }
            }
        }
        .navigationTitle("Timeline")
    }
}

private struct TimelineRowView: View {
    let night: SleepNight
    let maxInBed: TimeInterval

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .short
        df.timeStyle = .none
        return df
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(Self.dateFormatter.string(from: night.date))
                    .font(.subheadline)

                Spacer()

                // Hours label
                Text(TimelineRowView.hoursString(from: night.asleep))
                    .font(.subheadline.weight(.medium))
            }

            GeometryReader { geo in
                let fullWidth = geo.size.width
                let inBedRatio = ratio(duration: night.inBed, max: maxInBed)
                let asleepRatio = ratio(duration: night.asleep, max: night.inBed ?? maxInBed)

                let inBedWidth = fullWidth * CGFloat(inBedRatio)
                let asleepWidth = inBedWidth * CGFloat(asleepRatio)

                ZStack(alignment: .leading) {
                    // In-bed bar
                    Capsule()
                        .frame(width: inBedWidth, height: 14)
                        .foregroundStyle(.blue.opacity(0.25))

                    // Asleep bar 
                    Capsule()
                        .frame(width: asleepWidth, height: 14)
                        .foregroundStyle(.blue)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 16)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    // MARK: - Helpers

    private func ratio(duration: TimeInterval?, max: TimeInterval) -> Double {
        guard let duration = duration, duration > 0, max > 0 else { return 0 }
        return min(duration / max, 1)
    }

    static func hoursString(from duration: TimeInterval?) -> String {
        guard let duration = duration, duration > 0 else { return "—" }
        let hours = duration / 3600
        return String(format: "%.1f h", hours)
    }

    private var accessibilitySummary: String {
        let dateText = Self.dateFormatter.string(from: night.date)
        let inBedText = Self.hoursString(from: night.inBed)
        let asleepText = Self.hoursString(from: night.asleep)

        return "\(dateText), in bed \(inBedText), asleep \(asleepText)"
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var vm: SleepVM
    @State private var showShare = false
    @State private var exportURL: URL?
    @State private var showResetConfirm = false

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .short
        return df
    }()

    var body: some View {
        NavigationStack {
            Form {
                Section("About SleepSentinel") {
                    Text("SleepSentinel reads your Sleep Analysis data from the Health app to calculate in-bed time, asleep time, midpoints, and efficiency.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Text("All data stays on this device. Exporting a CSV is always a manual, user-initiated action.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    NavigationLink {
                        DataPolicyView()
                    } label: {
                        Label("Data & Privacy", systemImage: "shield.lefthalf.filled")
                    }
                }

                Section("Permissions") {
                    HStack {
                        Label("HealthKit access", systemImage: vm.hkAuthorized ? "checkmark.shield" : "exclamationmark.triangle")
                        Spacer()
                        Text(vm.hkAuthorized ? "Granted" : "Not granted")
                            .foregroundStyle(vm.hkAuthorized ? .green : .secondary)
                    }

                    Button {
                        vm.requestHKAuth()
                    } label: {
                        Label("Request / Refresh Health Access", systemImage: "heart.text.square")
                    }
                }

                Section("Data") {
                    Toggle("Using demo data", isOn: $vm.usingDemo)
                        .disabled(true)
                        .accessibilityHint("Read-only indicator")

                    Button {
                        Task { await vm.loadDemoData() }
                    } label: {
                        Label("Load Demo Data", systemImage: "play.circle")
                    }

                    if let last = vm.lastUpdate {
                        HStack {
                            Label("Last update", systemImage: "clock.arrow.circlepath")
                            Spacer()
                            Text(Self.dateFormatter.string(from: last))
                                .foregroundStyle(.secondary)
                                .font(.footnote)
                        }
                    }
                }

                Section("Export") {
                    Button {
                        exportURL = vm.exportCSV()
                        showShare = (exportURL != nil)
                    } label: {
                        Label("Export CSV", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityHint("Creates a CSV of all nights and opens the share sheet")
                }

                Section("Reset") {
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("Reset All Data", systemImage: "trash")
                    }
                    .accessibilityHint("Clears cached nights and demo data; Health app data is not changed")
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showShare) {
                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label("Share sleep.csv", systemImage: "square.and.arrow.up")
                    }
                    .padding()
                }
            }
            .confirmationDialog(
                "Reset all sleep data?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Reset All Data", role: .destructive) {
                    vm.resetAllData()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This clears all cached nights and demo data from SleepSentinel. Your Health data in the Health app is not modified.")
            }
        }
    }
}


