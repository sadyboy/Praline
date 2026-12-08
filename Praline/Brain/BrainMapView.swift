import SwiftUI

struct GameLaunch: Identifiable {
    let id = UUID()
    let skill: BrainSkill
    let level: Int
    let daily: Bool
}

struct BrainMapView: View {
    @EnvironmentObject var store: GameStore
    @State private var launch: GameLaunch?

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    dailyCard

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(BrainSkill.allCases) { skill in
                            NavigationLink(value: skill) {
                                IslandCard(skill: skill)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    NavigationLink {
                        BrainProfileView()
                    } label: {
                        profileTeaser
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .screenBackground()
            .navigationTitle("Islands")
            .navigationDestination(for: BrainSkill.self) { skill in
                IslandView(skill: skill)
            }
            .fullScreenCover(item: $launch) { l in
                GameContainerView(skill: l.skill, level: l.level, daily: l.daily)
            }
        }
    }

    private var dailyCard: some View {
        let skill = store.dailySkill
        let done = store.dailyDoneToday
        return HStack(spacing: 14) {
            IslandArt(skill: skill)
                .frame(width: 86, height: 86)
            VStack(alignment: .leading, spacing: 6) {
                Text("Daily puzzle")
                    .font(.rounded(13, .bold))
                    .foregroundColor(skill.color)
                Text(skill.gameName)
                    .font(.rounded(20, .heavy))
                    .foregroundColor(.cocoa)
                Text(done ? "Done for today. See you tomorrow!" : "Bonus +20 sugar for any star")
                    .font(.rounded(13))
                    .foregroundColor(.cocoaSoft)
                if !done {
                    Button("Play") {
                        Haptics.tap()
                        launch = GameLaunch(skill: skill, level: store.nextLevel(skill), daily: true)
                    }
                    .buttonStyle(SoftButtonStyle(color: skill.color))
                    .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    private var profileTeaser: some View {
        HStack(spacing: 14) {
            LayeredCakeView(layers: BrainSkill.allCases.map {
                CakeLayer(id: $0.rawValue, color: $0.color, value: Double(store.rating($0)) / 100)
            })
            .frame(width: 80, height: 100)
            VStack(alignment: .leading, spacing: 4) {
                Text("Your Brain Cake")
                    .font(.rounded(18, .heavy))
                    .foregroundColor(.cocoa)
                Text("Each layer grows with your recent scores. Keep it balanced!")
                    .font(.rounded(13))
                    .foregroundColor(.cocoaSoft)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .foregroundColor(.cocoaSoft)
        }
        .card()
    }
}

struct IslandCard: View {
    @EnvironmentObject var store: GameStore
    let skill: BrainSkill

    var body: some View {
        VStack(spacing: 6) {
            IslandArt(skill: skill)
                .frame(height: 110)
            Text(skill.island)
                .font(.rounded(15, .heavy))
                .foregroundColor(.cocoa)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(skill.skill)
                .font(.rounded(12, .semibold))
                .foregroundColor(skill.color)
            ProgressBar(value: Double(store.cleared(skill)) / Double(BrainSkill.levelCount), color: skill.color, height: 7)
            HStack(spacing: 3) {
                Image(systemName: "star.fill").font(.system(size: 10))
                Text("\(store.totalStars(skill))/\(BrainSkill.levelCount * 3)")
                    .font(.rounded(11, .bold))
            }
            .foregroundColor(.caramel)
        }
        .card(padding: 12)
    }
}

struct IslandView: View {
    private static let pathOffsets: [CGFloat] = [0, 60, 90, 60, 0, -60, -90, -60]
    @EnvironmentObject var store: GameStore
    let skill: BrainSkill
    @State private var launch: GameLaunch?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                IslandArt(skill: skill)
                    .frame(height: 190)
                VStack(spacing: 6) {
                    Text(skill.gameName)
                        .font(.rounded(24, .heavy))
                        .foregroundColor(.cocoa)
                    Text(skill.rules)
                        .font(.rounded(14))
                        .foregroundColor(.cocoaSoft)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 10) {
                        StatPill(icon: "gauge.medium", value: "Rating \(store.rating(skill))", color: skill.color)
                        StatPill(icon: "star.fill", value: "\(store.totalStars(skill))", color: .caramel)
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 10)

                levelPath
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(skill.island)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $launch) { l in
            GameContainerView(skill: l.skill, level: l.level, daily: l.daily)
        }
    }

    private var levelPath: some View {
        VStack(spacing: 4) {
            ForEach(1...BrainSkill.levelCount, id: \.self) { level in
                let unlocked = level <= store.cleared(skill) + 1
                let stars = store.stars(skill, level: level)
                let offset = Self.pathOffsets[(level - 1) % Self.pathOffsets.count]

                VStack(spacing: 4) {
                    Button {
                        guard unlocked else {
                            Haptics.error()
                            return
                        }
                        Haptics.tap()
                        launch = GameLaunch(skill: skill, level: level, daily: false)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(unlocked ? skill.color : Color.cocoa.opacity(0.12))
                                .shadow(color: unlocked ? skill.color.opacity(0.5) : .clear, radius: 6, x: 0, y: 4)
                            if unlocked {
                                Text("\(level)")
                                    .font(.rounded(22, .heavy))
                                    .foregroundColor(.white)
                            } else {
                                Image(systemName: "lock.fill")
                                    .foregroundColor(.cocoaSoft)
                            }
                        }
                        .frame(width: 62, height: 62)
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 2) {
                        ForEach(0..<3, id: \.self) { i in
                            Image(systemName: i < stars ? "star.fill" : "star")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(i < stars ? .caramel : .cocoa.opacity(0.2))
                        }
                    }
                }
                .offset(x: offset)
            }
        }
        .padding(.vertical, 10)
    }
}
