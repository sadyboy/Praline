import SwiftUI

/// Nougat Peaks — "Next in Line": find the rule behind a number sequence.
struct LogicGameView: View {
    let level: Int
    let onFinish: (Int) -> Void

    private struct Puzzle {
        let shown: [Int]
        let answer: Int
        let options: [Int]
        let hint: String
    }

    private let total = 8
    @State private var index = 0
    @State private var correct = 0
    @State private var puzzle: Puzzle?
    @State private var picked: Int?
    @State private var finished = false

    private let color = BrainSkill.logic.color

    var body: some View {
        VStack(spacing: 0) {
            GameHUD(title: "Question \(min(index + 1, total))/\(total)",
                    progress: Double(index) / Double(total),
                    trailing: "\(correct) correct",
                    color: color)
            Spacer()
            if let p = puzzle {
                VStack(spacing: 18) {
                    Text("What comes next?")
                        .font(.rounded(18, .bold))
                        .foregroundColor(.cocoaSoft)
                    HStack(spacing: 8) {
                        ForEach(Array(p.shown.enumerated()), id: \.offset) { _, n in
                            numberTile("\(n)", highlight: false)
                        }
                        numberTile(picked == nil ? "?" : "\(p.answer)", highlight: true)
                    }
                    .padding(.horizontal, 12)
                    if picked != nil {
                        Text(p.hint)
                            .font(.rounded(14, .semibold))
                            .foregroundColor(color)
                            .transition(.opacity)
                    }
                }
                Spacer()
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(p.options, id: \.self) { opt in
                        ChoiceButton(text: "\(opt)", state: state(for: opt, p), color: color) {
                            answer(opt, p)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            if puzzle == nil { puzzle = makePuzzle() }
        }
    }

    private func numberTile(_ text: String, highlight: Bool) -> some View {
        Text(text)
            .font(.rounded(22, .heavy))
            .monospacedDigit()
            .minimumScaleFactor(0.4)
            .lineLimit(1)
            .foregroundColor(highlight ? .white : .cocoa)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(highlight ? color : Color.white)
            )
    }

    private func state(for option: Int, _ p: Puzzle) -> ChoiceButton.ChoiceState {
        guard let picked else { return .idle }
        if option == p.answer { return .correct }
        if option == picked { return .wrong }
        return .idle
    }

    private func answer(_ option: Int, _ p: Puzzle) {
        guard picked == nil, !finished else { return }
        withAnimation { picked = option }
        if option == p.answer {
            correct += 1
            Haptics.success()
        } else {
            Haptics.error()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            picked = nil
            index += 1
            if index >= total {
                finished = true
                onFinish(Int((Double(correct) / Double(total) * 100).rounded()))
            } else {
                puzzle = makePuzzle()
            }
        }
    }

    private func makePuzzle() -> Puzzle {
        // Unlock more rule types as levels rise.
        let maxKind = min(7, 2 + level / 2)
        let kind = Int.random(in: 0...maxKind)
        var seq: [Int] = []
        var hint = ""

        switch kind {
        case 0:
            let start = Int.random(in: 1...20)
            let step = Int.random(in: 2...(4 + level))
            seq = (0..<5).map { start + $0 * step }
            hint = "Add \(step) each time"
        case 1:
            let step = Int.random(in: 2...(3 + level))
            let start = Int.random(in: (step * 5 + 1)...(step * 5 + 40))
            seq = (0..<5).map { start - $0 * step }
            hint = "Subtract \(step) each time"
        case 2:
            let start = Int.random(in: 1...4)
            let mult = Int.random(in: 2...3)
            seq = (0..<5).map { i in start * Int(pow(Double(mult), Double(i))) }
            hint = "Multiply by \(mult)"
        case 3:
            let a = Int.random(in: 1...5)
            let b = Int.random(in: 2...6)
            var v = Int.random(in: 1...10)
            for i in 0..<5 {
                seq.append(v)
                v += i % 2 == 0 ? a : b
            }
            hint = "Alternate +\(a) and +\(b)"
        case 4:
            let offset = Int.random(in: 1...4)
            seq = (0..<5).map { (i: Int) -> Int in (i + offset) * (i + offset) }
            hint = "Square numbers"
        case 5:
            var x = Int.random(in: 1...3)
            var y = Int.random(in: 2...5)
            seq = [x, y]
            for _ in 0..<3 {
                let z = x + y
                seq.append(z)
                x = y
                y = z
            }
            hint = "Add the two previous numbers"
        case 6:
            var v = Int.random(in: 1...6)
            var d = Int.random(in: 1...3)
            for _ in 0..<5 {
                seq.append(v)
                v += d
                d += 1
            }
            hint = "The gap grows by 1"
        default:
            let start = Int.random(in: 2...6)
            seq = (0..<5).map { i in i % 2 == 0 ? start + i : (start + i) * 2 }
            hint = "Every second number is doubled"
        }

        let answer = seq.removeLast()
        var options: Set<Int> = [answer]
        while options.count < 4 {
            let spread = max(3, abs(answer) / 6 + 2)
            let candidate = answer + Int.random(in: 1...spread) * (Bool.random() ? 1 : -1)
            options.insert(candidate)
        }
        return Puzzle(shown: seq, answer: answer, options: Array(options).shuffled(), hint: hint)
    }
}
