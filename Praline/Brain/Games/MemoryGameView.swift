import SwiftUI

/// Meringue Isle — "Pair Up": classic pairs matching.
struct MemoryGameView: View {
    let level: Int
    let onFinish: (Int) -> Void

    private struct Card: Identifiable {
        let id: Int
        let symbol: String
        let color: Color
        var faceUp = false
        var matched = false
    }

    private static let faces: [(String, Color)] = [
        ("heart.fill", .berry), ("star.fill", .lemon), ("moon.fill", .lavender),
        ("leaf.fill", .leaf), ("drop.fill", .sky), ("flame.fill", .caramel),
        ("bolt.fill", .lemon), ("cloud.fill", .sky), ("sun.max.fill", .caramel),
        ("snowflake", .sky), ("music.note", .lavender), ("crown.fill", .lemon)
    ]

    @State private var cards: [Card] = []
    @State private var firstPick: Int?
    @State private var locked = false
    @State private var moves = 0
    @State private var finished = false

    private var pairCount: Int { min(10, 3 + (level + 1) / 2) }

    private var columns: [GridItem] {
        let n = pairCount * 2 <= 8 ? 3 : 4
        return Array(repeating: GridItem(.flexible(), spacing: 10), count: n)
    }

    var body: some View {
        VStack(spacing: 0) {
            GameHUD(title: "Moves: \(moves)",
                    progress: Double(cards.filter(\.matched).count) / Double(max(1, cards.count)),
                    trailing: "\(cards.filter(\.matched).count / 2)/\(pairCount) pairs",
                    color: BrainSkill.memory.color)
            Spacer(minLength: 10)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(cards.indices, id: \.self) { i in
                    cardView(cards[i])
                        .aspectRatio(0.8, contentMode: .fit)
                        .onTapGesture { tap(i) }
                }
            }
            .padding(.horizontal, 20)
            Spacer(minLength: 10)
        }
        .onAppear(perform: setup)
    }

    private func cardView(_ card: Card) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [Color.sky.opacity(0.75), Color.sky],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(
                    SprinkleField(seed: UInt64(card.id + 3), count: 6, colors: [.white.opacity(0.6)])
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                )
                .opacity(card.faceUp || card.matched ? 0 : 1)

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .overlay(
                    Image(systemName: card.symbol)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(card.color)
                )
                .opacity(card.faceUp || card.matched ? 1 : 0)
        }
        .rotation3DEffect(.degrees(card.faceUp || card.matched ? 0 : 180), axis: (x: 0, y: 1, z: 0))
        .scaleEffect(card.matched ? 0.92 : 1)
        .opacity(card.matched ? 0.55 : 1)
        .shadow(color: Color.cocoa.opacity(0.1), radius: 4, x: 0, y: 3)
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: card.faceUp)
        .animation(.easeOut, value: card.matched)
    }

    private func setup() {
        guard cards.isEmpty else { return }
        let chosen = Array(Self.faces.shuffled().prefix(pairCount))
        var deck: [Card] = []
        for (i, face) in chosen.enumerated() {
            deck.append(Card(id: i * 2, symbol: face.0, color: face.1))
            deck.append(Card(id: i * 2 + 1, symbol: face.0, color: face.1))
        }
        cards = deck.shuffled()
    }

    private func tap(_ i: Int) {
        guard !locked, !finished, !cards[i].faceUp, !cards[i].matched else { return }
        Haptics.tap()
        cards[i].faceUp = true

        guard let first = firstPick else {
            firstPick = i
            return
        }
        moves += 1
        firstPick = nil

        if cards[first].symbol == cards[i].symbol {
            cards[first].matched = true
            cards[i].matched = true
            Haptics.success()
            if cards.allSatisfy(\.matched) { finish() }
        } else {
            locked = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                cards[first].faceUp = false
                cards[i].faceUp = false
                locked = false
            }
        }
    }

    private func finish() {
        finished = true
        let extra = max(0, moves - pairCount)
        let perMiss = max(4, 60 / pairCount)
        let score = max(10, 100 - extra * perMiss)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { onFinish(score) }
    }
}
