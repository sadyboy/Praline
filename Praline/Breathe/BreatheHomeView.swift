import SwiftUI

struct BreathLaunch: Identifiable {
    let id = UUID()
    let practice: BreathPractice
    let minutes: Int
}

struct BreatheHomeView: View {
    @EnvironmentObject var store: GameStore
    @State private var practice: BreathPractice = .box
    @State private var minutes = 2
    @State private var launch: BreathLaunch?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    hero
                    practicePicker
                    durationPicker

                    Button {
                        Haptics.tap()
                        launch = BreathLaunch(practice: practice, minutes: minutes)
                    } label: {
                        Label("Start stirring", systemImage: "play.fill")
                    }
                    .buttonStyle(CandyButtonStyle(color: practice.color))

                    HStack(spacing: 12) {
                        NavigationLink {
                            SwirlGalleryView()
                        } label: {
                            ActionTile(title: "Swirl Gallery",
                                       subtitle: "\(store.data.arts.count) collected",
                                       icon: "sparkles", color: .caramel)
                        }
                        NavigationLink {
                            MoodJournalView()
                        } label: {
                            ActionTile(title: "Mood Journal",
                                       subtitle: "\(store.data.moods.count) entries",
                                       icon: "face.smiling", color: .sky)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .screenBackground()
            .navigationTitle("Breathe")
            .fullScreenCover(item: $launch) { l in
                BreathSessionView(practice: l.practice, minutes: l.minutes)
            }
        }
    }

    private var hero: some View {
        let todayMin = Int(store.breathSeconds(on: Date()) / 60)
        return VStack(spacing: 10) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                CaramelPatternView(seed: 2024, hue: practice.hue, petals: 5, rings: 6,
                                   progress: 1, spin: t.truncatingRemainder(dividingBy: 360) * 0.15)
            }
            .frame(height: 200)
            Text("Turn each slow breath into a caramel swirl")
                .font(.rounded(15, .semibold))
                .foregroundColor(.cocoaSoft)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                StatPill(icon: "clock.fill", value: "\(todayMin) min today", color: .mintGreen)
                StatPill(icon: "wind", value: "\(store.data.breathLogs.count) sessions", color: .sky)
            }
        }
        .card()
    }

    private var practicePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Choose a rhythm")
            ForEach(BreathPractice.allCases) { p in
                Button {
                    Haptics.tap()
                    withAnimation(.easeInOut) { practice = p }
                } label: {
                    HStack(spacing: 12) {
                        IconBadge(icon: p.icon, color: p.color, size: 42)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.name)
                                .font(.rounded(16, .bold))
                                .foregroundColor(.cocoa)
                            Text(p.subtitle)
                                .font(.rounded(13))
                                .foregroundColor(.cocoaSoft)
                        }
                        Spacer()
                        Image(systemName: practice == p ? "largecircle.fill.circle" : "circle")
                            .font(.system(size: 22))
                            .foregroundColor(practice == p ? p.color : .cocoa.opacity(0.2))
                    }
                    .card(padding: 12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(practice == p ? p.color : Color.clear, lineWidth: 2)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var durationPicker: some View {
        HStack(spacing: 10) {
            ForEach([1, 2, 3, 5], id: \.self) { m in
                Button {
                    Haptics.tap()
                    minutes = m
                } label: {
                    Text("\(m) min")
                        .font(.rounded(15, .bold))
                        .foregroundColor(minutes == m ? .white : .cocoa)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(minutes == m ? practice.color : Color.white)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
