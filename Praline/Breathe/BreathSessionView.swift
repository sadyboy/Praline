import SwiftUI

struct BreathSessionView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss

    let practice: BreathPractice
    let minutes: Int

    @State private var resumedAt = Date()
    @State private var accumulated: Double = 0
    @State private var paused = false
    @State private var lastStepIndex = -1
    @State private var art: CaramelArt?
    @State private var seed = UInt64.random(in: 1...UInt64.max)
    @State private var petals = Int.random(in: 3...7)
    @State private var mood: Int?
    @State private var note = ""

    private let ticker = Timer.publish(every: 0.2, on: .main, in: .common).autoconnect()

    private var total: Double {
        // Round up to whole breathing cycles so a session never ends mid-breath.
        let cycles = ceil(Double(minutes * 60) / practice.cycleLength)
        return cycles * practice.cycleLength
    }

    private var plannedRings: Int {
        max(2, min(9, Int(total / practice.cycleLength)))
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.cream, practice.color.opacity(0.25)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            if let art {
                finishedView(art)
                    .transition(.opacity)
            } else {
                sessionView
            }
        }
        .animation(.easeInOut(duration: 0.4), value: art?.id)
        .onReceive(ticker) { _ in tick() }
    }

    // MARK: Session

    private func elapsed(at date: Date) -> Double {
        paused ? accumulated : accumulated + date.timeIntervalSince(resumedAt)
    }

    private struct PhaseInfo {
        let step: BreathStep
        let index: Int
        let progress: Double
        let remaining: Double
        let cycle: Int
    }

    private func phase(at t: Double) -> PhaseInfo {
        let steps = practice.steps
        let cycle = Int(t / practice.cycleLength)
        var local = t.truncatingRemainder(dividingBy: practice.cycleLength)
        for (i, step) in steps.enumerated() {
            if local < step.seconds {
                return PhaseInfo(step: step, index: cycle * steps.count + i,
                                 progress: local / step.seconds,
                                 remaining: step.seconds - local, cycle: cycle)
            }
            local -= step.seconds
        }
        let last = steps[steps.count - 1]
        return PhaseInfo(step: last, index: cycle * steps.count + steps.count - 1,
                         progress: 1, remaining: 0, cycle: cycle)
    }

    private func scale(for info: PhaseInfo) -> Double {
        let small = 0.62
        let big = 1.0
        let eased = 0.5 - cos(info.progress * Double.pi) / 2
        switch info.step.phase {
        case .inhale: return small + (big - small) * eased
        case .hold: return big
        case .exhale: return big - (big - small) * eased
        case .rest: return small
        }
    }

    private var sessionView: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: paused)) { context in
            let t = min(total, elapsed(at: context.date))
            let info = phase(at: t)
            let progress = t / total

            VStack(spacing: 0) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.cocoa)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(Color.white))
                    }
                    Spacer()
                    Text(practice.name)
                        .font(.rounded(17, .heavy))
                        .foregroundColor(.cocoa)
                    Spacer()
                    Text(timeString(total - t))
                        .font(.rounded(15, .bold))
                        .monospacedDigit()
                        .foregroundColor(.cocoaSoft)
                        .frame(width: 50, alignment: .trailing)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                Spacer()

                ZStack {
                    Circle()
                        .fill(practice.color.opacity(0.15))
                        .scaleEffect(scale(for: info) * 1.12)
                    CaramelPatternView(seed: seed, hue: practice.hue, petals: petals,
                                       rings: plannedRings, progress: max(0.02, progress),
                                       spin: t * 0.08)
                        .scaleEffect(scale(for: info))
                        .shadow(color: practice.color.opacity(0.4), radius: 20, x: 0, y: 10)
                }
                .frame(width: 290, height: 290)

                Spacer()

                Text(info.step.phase.label)
                    .font(.rounded(34, .heavy))
                    .foregroundColor(.cocoa)
                Text("\(Int(ceil(info.remaining)))")
                    .font(.rounded(22, .bold))
                    .monospacedDigit()
                    .foregroundColor(practice.color)
                    .padding(.top, 2)
                Text("Breath \(info.cycle + 1) of \(Int(total / practice.cycleLength))")
                    .font(.rounded(13))
                    .foregroundColor(.cocoaSoft)
                    .padding(.top, 6)

                Spacer()

                HStack(spacing: 12) {
                    Button {
                        togglePause()
                    } label: {
                        Label(paused ? "Resume" : "Pause", systemImage: paused ? "play.fill" : "pause.fill")
                    }
                    .buttonStyle(CandyButtonStyle(color: practice.color))

                    Button {
                        complete()
                    } label: {
                        Label("Finish", systemImage: "checkmark")
                    }
                    .buttonStyle(CandyButtonStyle(color: .cocoaSoft))
                    .disabled(elapsed(at: Date()) < 20)
                    .opacity(elapsed(at: Date()) < 20 ? 0.5 : 1)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }

    private func timeString(_ seconds: Double) -> String {
        let s = max(0, Int(ceil(seconds)))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    private func togglePause() {
        Haptics.tap()
        if paused {
            resumedAt = Date()
            paused = false
        } else {
            accumulated += Date().timeIntervalSince(resumedAt)
            paused = true
        }
    }

    private func tick() {
        guard art == nil, !paused else { return }
        let t = elapsed(at: Date())
        if t >= total {
            complete()
            return
        }
        let info = phase(at: t)
        if info.index != lastStepIndex {
            lastStepIndex = info.index
            Haptics.soft()
        }
    }

    private func complete() {
        guard art == nil else { return }
        let t = min(total, elapsed(at: Date()))
        paused = true
        accumulated = t
        let made = store.recordBreath(practice: practice, seconds: t, cycles: max(2, Int(Double(plannedRings) * t / total)), seed: seed, petals: petals)
        Haptics.success()
        art = made
    }

    // MARK: Finished

    private func finishedView(_ art: CaramelArt) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                Text("Your caramel swirl")
                    .font(.rounded(28, .heavy))
                    .foregroundColor(.cocoa)
                    .padding(.top, 30)
                CaramelPatternView(seed: art.seed, hue: art.hue, petals: art.petals, rings: art.rings)
                    .frame(width: 240, height: 240)
                    .shadow(color: practice.color.opacity(0.4), radius: 20, x: 0, y: 10)
                Text("\(Int(art.seconds / 60)) min \(Int(art.seconds) % 60) s of calm  ·  saved to your gallery")
                    .font(.rounded(14))
                    .foregroundColor(.cocoaSoft)

                VStack(alignment: .leading, spacing: 12) {
                    Text("How do you feel now?")
                        .font(.rounded(17, .bold))
                        .foregroundColor(.cocoa)
                    MoodPicker(selection: $mood)
                    TextField("Add a note (optional)", text: $note)
                        .font(.rounded(15))
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.cream))
                }
                .card()

                Button(mood == nil ? "Done" : "Save mood & finish") {
                    if let mood {
                        store.addMood(mood, note: note.trimmingCharacters(in: .whitespacesAndNewlines))
                    }
                    dismiss()
                }
                .buttonStyle(CandyButtonStyle(color: practice.color))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
        }
    }
}

struct MoodPicker: View {
    @Binding var selection: Int?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { m in
                Button {
                    Haptics.tap()
                    selection = m
                } label: {
                    VStack(spacing: 4) {
                        MascotView(color: MoodScale.color(m), mood: MoodScale.mascotMood(m), animated: false)
                            .frame(width: 48, height: 48)
                        Text(MoodScale.label(m))
                            .font(.rounded(11, .semibold))
                            .foregroundColor(selection == m ? .cocoa : .cocoaSoft)
                    }
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(selection == m ? MoodScale.color(m).opacity(0.2) : Color.clear)
                    )
                    .scaleEffect(selection == m ? 1.05 : 1)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.spring(response: 0.3), value: selection)
    }
}
