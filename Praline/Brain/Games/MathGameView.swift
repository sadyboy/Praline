import SwiftUI

/// Toffee Cove — "Quick Sums": timed mental arithmetic.
struct MathGameView: View {
    let level: Int
    let onFinish: (Int) -> Void

    private struct Question {
        let text: String
        let answer: Int
        let options: [Int]
    }

    private let duration: Double = 45
    @State private var timeLeft: Double = 45
    @State private var question: Question?
    @State private var correct = 0
    @State private var wrong = 0
    @State private var picked: Int?
    @State private var finished = false

    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    private var target: Int { 8 + level }
    private let color = BrainSkill.numbers.color

    var body: some View {
        VStack(spacing: 0) {
            GameHUD(title: "Correct: \(correct)/\(target)",
                    progress: timeLeft / duration,
                    trailing: "\(Int(ceil(timeLeft)))s",
                    color: timeLeft < 10 ? .berry : color)
            Spacer()
            if let q = question {
                Text(q.text)
                    .font(.rounded(52, .heavy))
                    .monospacedDigit()
                    .foregroundColor(.cocoa)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .padding(.horizontal, 20)
                Text("= ?")
                    .font(.rounded(24, .bold))
                    .foregroundColor(.cocoaSoft)
                    .padding(.top, 4)
                Spacer()
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(q.options, id: \.self) { opt in
                        ChoiceButton(text: "\(opt)", state: state(for: opt, in: q), color: color) {
                            answer(opt, q)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            if question == nil { question = makeQuestion() }
        }
        .onReceive(timer) { _ in
            guard !finished else { return }
            timeLeft = max(0, timeLeft - 0.1)
            if timeLeft <= 0 { finish() }
        }
    }

    private func state(for option: Int, in q: Question) -> ChoiceButton.ChoiceState {
        guard let picked else { return .idle }
        if option == q.answer { return .correct }
        if option == picked { return .wrong }
        return .idle
    }

    private func answer(_ option: Int, _ q: Question) {
        guard picked == nil, !finished else { return }
        picked = option
        if option == q.answer {
            correct += 1
            Haptics.success()
        } else {
            wrong += 1
            Haptics.error()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            picked = nil
            if correct >= target {
                finish()
            } else {
                question = makeQuestion()
            }
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        let base = Double(correct) / Double(target) * 100
        let score = Int(max(0, min(100, base - Double(wrong * 5))).rounded())
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onFinish(score) }
    }

    private func makeQuestion() -> Question {
        let maxN = 10 + level * 5
        var ops = ["+", "−"]
        if level >= 4 { ops.append("×") }
        if level >= 7 { ops.append("÷") }
        let op = ops.randomElement() ?? "+"

        var a = 0
        var b = 0
        var result = 0
        switch op {
        case "+":
            a = Int.random(in: 1...maxN)
            b = Int.random(in: 1...maxN)
            result = a + b
        case "−":
            a = Int.random(in: 2...maxN)
            b = Int.random(in: 1...a)
            result = a - b
        case "×":
            a = Int.random(in: 2...(3 + level))
            b = Int.random(in: 2...9)
            result = a * b
        default:
            b = Int.random(in: 2...9)
            result = Int.random(in: 2...(3 + level))
            a = b * result
        }

        var options: Set<Int> = [result]
        while options.count < 4 {
            let delta = Int.random(in: 1...max(3, result / 5 + 2)) * (Bool.random() ? 1 : -1)
            let candidate = result + delta
            if candidate >= 0 { options.insert(candidate) }
        }
        return Question(text: "\(a) \(op) \(b)", answer: result, options: Array(options).shuffled())
    }
}
