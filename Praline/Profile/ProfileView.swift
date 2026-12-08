import SwiftUI
import Charts

struct ProfileView: View {
    @EnvironmentObject var store: GameStore

    private struct ActivityPoint: Identifiable {
        let id = UUID()
        let day: String
        let kind: String
        let value: Int
    }

    private let statColumns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header

                    LazyVGrid(columns: statColumns, spacing: 12) {
                        stat("\(store.totalHabitChecks)", "Habit days", "checkmark.circle.fill", .berry)
                        stat("\(store.bestStreak)", "Best streak", "flame.fill", .caramel)
                        stat("\(store.totalBaked)", "Baked", "birthday.cake.fill", .lemon)
                        stat("\(store.data.puzzleLogs.count)", "Puzzles", "puzzlepiece.fill", .lavender)
                        stat("\(store.breathMinutesTotal)", "Calm min", "wind", .mintGreen)
                        stat("\(store.data.arts.count)", "Swirls", "sparkles", .sky)
                    }

                    activityChart

                    VStack(spacing: 0) {
                        NavigationLink {
                            AchievementsView()
                        } label: {
                            menuRow("Achievements",
                                    detail: "\(store.data.unlockedAchievements.count)/\(GameStore.achievements.count)",
                                    icon: "rosette", color: .lemon)
                        }
                        Divider().padding(.leading, 60)
                        NavigationLink {
                            BrainProfileView()
                        } label: {
                            menuRow("Brain Cake", detail: nil, icon: "brain.head.profile", color: .lavender)
                        }
                        Divider().padding(.leading, 60)
                        NavigationLink {
                            MoodJournalView()
                        } label: {
                            menuRow("Mood Journal", detail: nil, icon: "face.smiling", color: .sky)
                        }
                        Divider().padding(.leading, 60)
                        NavigationLink {
                            SettingsView()
                        } label: {
                            menuRow("Settings", detail: nil, icon: "gearshape.fill", color: .cocoaSoft)
                        }
                    }
                    .buttonStyle(.plain)
                    .card(padding: 6)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .screenBackground()
            .navigationTitle("Me")
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            MascotView(color: .berry, mood: .happy)
                .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 6) {
                Text(store.data.bakeryName)
                    .font(.rounded(22, .heavy))
                    .foregroundColor(.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("Bakery level \(store.level)  ·  \(store.data.xp) XP")
                    .font(.rounded(14, .semibold))
                    .foregroundColor(.cocoaSoft)
                ProgressBar(value: store.levelProgress, color: .caramel)
                HStack(spacing: 8) {
                    StatPill(icon: "sparkles", value: "\(store.data.sugar)", color: .berry)
                    StatPill(icon: "rosette", value: "\(store.data.unlockedAchievements.count)", color: .lemon)
                }
            }
        }
        .card()
    }

    private var activityChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Last 7 days", subtitle: "Habits, puzzles and breathing minutes")
            Chart(activity) { p in
                BarMark(x: .value("Day", p.day), y: .value("Count", p.value))
                    .foregroundStyle(by: .value("Type", p.kind))
                    .cornerRadius(4)
            }
            .chartForegroundStyleScale([
                "Habits": Color.berry,
                "Puzzles": Color.lavender,
                "Breathing": Color.mintGreen
            ])
            .frame(height: 190)
        }
        .card()
    }

    private var activity: [ActivityPoint] {
        DayKey.days(back: 7).flatMap { day -> [ActivityPoint] in
            let label = DayKey.shortWeekday(day)
            return [
                ActivityPoint(day: label, kind: "Habits", value: store.habitsDone(on: day)),
                ActivityPoint(day: label, kind: "Puzzles", value: store.puzzles(on: day)),
                ActivityPoint(day: label, kind: "Breathing", value: Int((store.breathSeconds(on: day) / 60).rounded()))
            ]
        }
    }

    private func stat(_ value: String, _ label: String, _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(color)
            Text(value)
                .font(.rounded(20, .heavy))
                .foregroundColor(.cocoa)
                .monospacedDigit()
            Text(label)
                .font(.rounded(11, .semibold))
                .foregroundColor(.cocoaSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
    }

    private func menuRow(_ title: String, detail: String?, icon: String, color: Color) -> some View {
        HStack(spacing: 14) {
            IconBadge(icon: icon, color: color, size: 38)
            Text(title)
                .font(.rounded(16, .semibold))
                .foregroundColor(.cocoa)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.rounded(14, .semibold))
                    .foregroundColor(.cocoaSoft)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.cocoaSoft.opacity(0.6))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

struct AchievementsView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(GameStore.achievements) { a in
                    let unlocked = store.data.unlockedAchievements.contains(a.id)
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(unlocked ? a.color : Color.cocoa.opacity(0.08))
                            Image(systemName: unlocked ? a.icon : "lock.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(unlocked ? .white : .cocoaSoft.opacity(0.6))
                        }
                        .frame(width: 52, height: 52)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(a.title)
                                .font(.rounded(16, .bold))
                                .foregroundColor(unlocked ? .cocoa : .cocoaSoft)
                            Text(a.detail)
                                .font(.rounded(13))
                                .foregroundColor(.cocoaSoft)
                        }
                        Spacer(minLength: 0)
                        if unlocked {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(.mintGreen)
                        }
                    }
                    .card(padding: 12)
                    .opacity(unlocked ? 1 : 0.75)
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Achievements")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: GameStore
    @State private var name = ""
    @State private var reminderTime = Date()
    @State private var confirmReset = false
    @State private var permissionDenied = false

    var body: some View {
        Form {
            Section("Bakery") {
                TextField("Bakery name", text: $name)
                    .font(.rounded(16, .semibold))
                    .onSubmit(saveName)
                    .submitLabel(.done)
            }

            Section {
                Toggle("Haptic feedback", isOn: Binding(
                    get: { store.data.settings.haptics },
                    set: { store.setHaptics($0) }
                ))
                Toggle("Daily reminder", isOn: Binding(
                    get: { store.data.settings.reminderOn },
                    set: { setReminder($0) }
                ))
                if store.data.settings.reminderOn {
                    DatePicker("Remind me at", selection: $reminderTime, displayedComponents: .hourAndMinute)
                        .onChange(of: reminderTime) { newValue in
                            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                            store.data.settings.reminderHour = c.hour ?? 19
                            store.data.settings.reminderMinute = c.minute ?? 0
                            Reminders.schedule(hour: c.hour ?? 19, minute: c.minute ?? 0)
                        }
                }
                if permissionDenied {
                    Text("Notifications are turned off for \(AppInfo.name). You can enable them in iOS Settings.")
                        .font(.rounded(13))
                        .foregroundColor(.berry)
                }
            } header: {
                Text("Preferences")
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(AppInfo.name) — \(AppInfo.tagline)")
                        .font(.rounded(15, .bold))
                    Text("All sweets in this game are imaginary. Your real progress comes from water, sleep, movement, learning, kindness and calm breathing. Your data stays on this device.")
                        .font(.rounded(13))
                        .foregroundColor(.secondary)
                    Text("The breathing exercises are for relaxation and are not medical advice.")
                        .font(.rounded(12))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            } header: {
                Text("About")
            }

            Section {
                Button("Reset all progress", role: .destructive) {
                    confirmReset = true
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.cream.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            name = store.data.bakeryName
            var c = DateComponents()
            c.hour = store.data.settings.reminderHour
            c.minute = store.data.settings.reminderMinute
            reminderTime = Calendar.current.date(from: c) ?? Date()
        }
        .onDisappear(perform: saveName)
        .confirmationDialog("Reset everything?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset progress", role: .destructive) {
                store.resetAll()
            }
        } message: {
            Text("Habits, ingredients, recipes, puzzles, swirls and moods will be permanently deleted. This can't be undone.")
        }
    }

    private func saveName() {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean != store.data.bakeryName else { return }
        store.data.bakeryName = clean
    }

    private func setReminder(_ on: Bool) {
        if on {
            Reminders.requestPermission { granted in
                if granted {
                    store.data.settings.reminderOn = true
                    permissionDenied = false
                    Reminders.schedule(hour: store.data.settings.reminderHour,
                                       minute: store.data.settings.reminderMinute)
                } else {
                    store.data.settings.reminderOn = false
                    permissionDenied = true
                }
            }
        } else {
            store.data.settings.reminderOn = false
            Reminders.cancel()
        }
    }
}
