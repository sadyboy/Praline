import SwiftUI

struct GameContainerView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss

    let skill: BrainSkill
    @State var level: Int
    let daily: Bool

    private enum Stage: Equatable {
        case intro, playing, result(Int)
    }

    @State private var stage: Stage = .intro
    @State private var reward: PuzzleReward?
    @State private var runID = UUID()

    init(skill: BrainSkill, level: Int, daily: Bool) {
        self.skill = skill
        self._level = State(initialValue: level)
        self.daily = daily
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            switch stage {
            case .intro:
                intro
            case .playing:
                game
                    .id(runID)
                    .transition(.opacity)
            case .result(let score):
                result(score: score)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .background(
            ZStack {
                Color.cream
                skill.color.opacity(0.08)
            }
            .ignoresSafeArea()
        )
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: stage)
    }

    private var topBar: some View {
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
            VStack(spacing: 0) {
                Text(skill.island)
                    .font(.rounded(12, .semibold))
                    .foregroundColor(.cocoaSoft)
                Text("Level \(level)" + (daily ? "  ·  Daily" : ""))
                    .font(.rounded(16, .heavy))
                    .foregroundColor(.cocoa)
            }
            Spacer()
            Color.clear.frame(width: 38, height: 38)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    @ViewBuilder
    private var game: some View {
        let finish: (Int) -> Void = { score in
            reward = store.recordPuzzle(skill: skill, level: level, score: score, daily: daily)
            stage = .result(score)
        }
        switch skill {
        case .logic: LogicGameView(level: level, onFinish: finish)
        case .memory: MemoryGameView(level: level, onFinish: finish)
        case .focus: FocusGameView(level: level, onFinish: finish)
        case .numbers: MathGameView(level: level, onFinish: finish)
        }
    }

    private var intro: some View {
        VStack(spacing: 22) {
            Spacer()
            IslandArt(skill: skill)
                .frame(height: 200)
            Text(skill.gameName)
                .font(.rounded(30, .heavy))
                .foregroundColor(.cocoa)
            Text(skill.rules)
                .font(.rounded(16))
                .foregroundColor(.cocoaSoft)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            HStack(spacing: 8) {
                starHint(1, "40+")
                starHint(2, "70+")
                starHint(3, "90+")
            }
            Spacer()
            Button("Start") {
                Haptics.tap()
                runID = UUID()
                stage = .playing
            }
            .buttonStyle(CandyButtonStyle(color: skill.color))
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    private func starHint(_ n: Int, _ text: String) -> some View {
        HStack(spacing: 2) {
            ForEach(0..<n, id: \.self) { _ in
                Image(systemName: "star.fill").font(.system(size: 10))
            }
            Text(text).font(.rounded(12, .bold))
        }
        .foregroundColor(.caramel)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.white))
    }

    private func result(score: Int) -> some View {
        let stars = GameStore.stars(for: score)
        let canNext = stars > 0 && level < BrainSkill.levelCount
        let mood: MascotMood = stars == 3 ? .wow : (stars > 0 ? .happy : .sad)

        return VStack(spacing: 18) {
            Spacer()
            MascotView(color: skill.color, mood: mood)
                .frame(width: 150, height: 150)
            Text(stars > 0 ? (stars == 3 ? "Perfect!" : "Well done!") : "Almost there")
                .font(.rounded(32, .heavy))
                .foregroundColor(.cocoa)
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < stars ? "star.fill" : "star")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(i < stars ? .caramel : .cocoa.opacity(0.2))
                        .scaleEffect(i < stars ? 1 : 0.85)
                }
            }
            Text("Score \(score)")
                .font(.rounded(20, .bold))
                .foregroundColor(.cocoaSoft)

            if let reward {
                HStack(spacing: 8) {
                    StatPill(icon: "sparkles", value: "+\(reward.sugar)", color: .berry)
                    StatPill(icon: "star.fill", value: "+\(reward.xp) XP", color: .caramel)
                    if let ing = reward.ingredient {
                        StatPill(icon: ing.symbol, value: "+1 \(ing.name)", color: ing.color)
                    }
                }
                if reward.dailyBonus {
                    Text("Daily bonus collected!")
                        .font(.rounded(14, .bold))
                        .foregroundColor(.mintGreen)
                }
            }
            if stars == 0 {
                Text("Get 40 points or more to clear this level.")
                    .font(.rounded(14))
                    .foregroundColor(.cocoaSoft)
            }
            Spacer()
            VStack(spacing: 12) {
                if canNext && !daily {
                    Button("Next level") {
                        Haptics.tap()
                        level += 1
                        reward = nil
                        stage = .intro
                    }
                    .buttonStyle(CandyButtonStyle(color: skill.color))
                }
                Button("Play again") {
                    Haptics.tap()
                    reward = nil
                    runID = UUID()
                    stage = .playing
                }
                .buttonStyle(CandyButtonStyle(color: canNext && !daily ? .cocoaSoft : skill.color))
                Button("Back to map") { dismiss() }
                    .font(.rounded(16, .semibold))
                    .foregroundColor(.cocoaSoft)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
}

// MARK: - Shared game UI

struct GameHUD: View {
    let title: String
    let progress: Double
    var trailing: String
    var color: Color

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.rounded(15, .bold))
                    .foregroundColor(.cocoa)
                Spacer()
                Text(trailing)
                    .font(.rounded(15, .bold))
                    .monospacedDigit()
                    .foregroundColor(color)
            }
            ProgressBar(value: progress, color: color, height: 8)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }
}

struct ChoiceButton: View {
    let text: String
    var state: ChoiceState = .idle
    var color: Color
    let action: () -> Void

    enum ChoiceState { case idle, correct, wrong }

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.rounded(24, .heavy))
                .monospacedDigit()
                .foregroundColor(state == .idle ? .cocoa : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 70)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(fill)
                        .shadow(color: Color.cocoa.opacity(0.08), radius: 6, x: 0, y: 3)
                )
        }
        .buttonStyle(.plain)
    }

    private var fill: Color {
        switch state {
        case .idle: return .white
        case .correct: return .mintGreen
        case .wrong: return .berry
        }
    }
}
