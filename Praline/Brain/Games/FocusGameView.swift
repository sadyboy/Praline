import SwiftUI

/// Jelly Reef — "Odd Jelly Out": find the tile with a slightly different shade.
struct FocusGameView: View {
    let level: Int
    let onFinish: (Int) -> Void

    private let rounds = 10
    private let roundTime: Double = 6

    @State private var round = 0
    @State private var points = 0.0
    @State private var oddIndex = 0
    @State private var baseHue = 0.0
    @State private var timeLeft: Double = 6
    @State private var flash: Bool?
    @State private var finished = false

    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    private var gridSize: Int { min(6, 3 + (level - 1) / 3 + round / 5) }
    private var hueDelta: Double { max(0.02, 0.13 - Double(level) * 0.007 - Double(round) * 0.004) }

    var body: some View {
        VStack(spacing: 0) {
            GameHUD(title: "Round \(min(round + 1, rounds))/\(rounds)",
                    progress: timeLeft / roundTime,
                    trailing: "\(Int(points))",
                    color: BrainSkill.focus.color)
            Spacer()
            let n = gridSize
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: n), spacing: 8) {
                ForEach(0..<(n * n), id: \.self) { i in
                    jelly(odd: i == oddIndex)
                        .aspectRatio(1, contentMode: .fit)
                        .onTapGesture { tap(i) }
                }
            }
            .padding(.horizontal, 20)
            .id(round)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
            Spacer()
            Text(flash == nil ? "Tap the jelly that looks different" : (flash == true ? "Nice eye!" : "Not that one"))
                .font(.rounded(16, .semibold))
                .foregroundColor(flash == false ? .berry : .cocoaSoft)
                .padding(.bottom, 30)
        }
        .onAppear(perform: newRound)
        .onReceive(timer) { _ in
            guard !finished, flash == nil else { return }
            timeLeft = max(0, timeLeft - 0.1)
            if timeLeft <= 0 { resolve(correct: false) }
        }
    }

    private func jelly(odd: Bool) -> some View {
        let hue = odd ? (baseHue + hueDelta).truncatingRemainder(dividingBy: 1) : baseHue
        let color = Color(hue: hue, saturation: 0.55, brightness: 0.92)
        return ZStack {
            UnevenTopRect()
                .fill(LinearGradient(colors: [color.opacity(0.8), color], startPoint: .top, endPoint: .bottom))
            Ellipse()
                .fill(Color.white.opacity(0.4))
                .frame(width: 10, height: 16)
                .offset(x: -8, y: -6)
        }
        .overlay(
            UnevenTopRect()
                .stroke(Color.mintGreen, lineWidth: flash != nil && odd ? 4 : 0)
        )
    }

    private func newRound() {
        baseHue = Double.random(in: 0...1)
        oddIndex = Int.random(in: 0..<(gridSize * gridSize))
        timeLeft = roundTime
        flash = nil
    }

    private func tap(_ i: Int) {
        guard flash == nil, !finished else { return }
        resolve(correct: i == oddIndex)
    }

    private func resolve(correct: Bool) {
        if correct {
            points += 7 + 3 * (timeLeft / roundTime)
            Haptics.success()
        } else {
            Haptics.error()
        }
        withAnimation { flash = correct }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            if round + 1 >= rounds {
                finished = true
                onFinish(Int(min(100, points.rounded())))
            } else {
                withAnimation(.spring()) {
                    round += 1
                    newRound()
                }
            }
        }
    }
}
