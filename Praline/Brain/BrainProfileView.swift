import SwiftUI
import Charts

struct BrainProfileView: View {
    @EnvironmentObject var store: GameStore

    private struct DayCount: Identifiable {
        let id = UUID()
        let day: String
        let skill: String
        let count: Int
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    LayeredCakeView(layers: BrainSkill.allCases.map {
                        CakeLayer(id: $0.rawValue, color: $0.color, value: Double(store.rating($0)) / 100)
                    })
                    .frame(height: 260)
                    .padding(.horizontal, 40)
                    Text(balanceText)
                        .font(.rounded(15, .semibold))
                        .foregroundColor(.cocoaSoft)
                        .multilineTextAlignment(.center)
                }
                .card()

                VStack(spacing: 12) {
                    SectionHeader(title: "Skill ratings", subtitle: "Average of your last 10 games per island")
                    ForEach(BrainSkill.allCases) { skill in
                        HStack(spacing: 12) {
                            IconBadge(icon: skill.icon, color: skill.color, size: 36)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(skill.skill)
                                        .font(.rounded(15, .bold))
                                        .foregroundColor(.cocoa)
                                    Spacer()
                                    Text("\(store.rating(skill))")
                                        .font(.rounded(15, .heavy))
                                        .monospacedDigit()
                                        .foregroundColor(skill.color)
                                }
                                ProgressBar(value: Double(store.rating(skill)) / 100, color: skill.color, height: 8)
                            }
                        }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "This week", subtitle: "Puzzles played per day")
                    Chart(weekData) { item in
                        BarMark(x: .value("Day", item.day), y: .value("Games", item.count))
                            .foregroundStyle(by: .value("Island", item.skill))
                            .cornerRadius(4)
                    }
                    .chartForegroundStyleScale([
                        BrainSkill.logic.skill: BrainSkill.logic.color,
                        BrainSkill.memory.skill: BrainSkill.memory.color,
                        BrainSkill.focus.skill: BrainSkill.focus.color,
                        BrainSkill.numbers.skill: BrainSkill.numbers.color
                    ])
                    .frame(height: 180)
                }
                .card()

                HStack(spacing: 12) {
                    miniStat("\(store.data.puzzleLogs.count)", "Games played", "gamecontroller.fill", .lavender)
                    miniStat("\(store.data.brainStars.values.reduce(0, +))", "Stars", "star.fill", .caramel)
                    miniStat("\(store.data.dailyDone.count)", "Dailies", "calendar", .sky)
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Brain Cake")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var balanceText: String {
        let ratings = BrainSkill.allCases.map { store.rating($0) }
        guard ratings.contains(where: { $0 > 0 }) else {
            return "Play a puzzle on any island to bake the first layer."
        }
        let lowest = BrainSkill.allCases.min { store.rating($0) < store.rating($1) } ?? .logic
        return "Your thinnest layer is \(lowest.skill). A game on \(lowest.island) would balance the cake."
    }

    private var weekData: [DayCount] {
        var result: [DayCount] = []
        for day in DayKey.days(back: 7) {
            let label = DayKey.shortWeekday(day)
            for skill in BrainSkill.allCases {
                let n = store.data.puzzleLogs.filter {
                    $0.skill == skill && Calendar.current.isDate($0.date, inSameDayAs: day)
                }.count
                result.append(DayCount(day: label, skill: skill.skill, count: n))
            }
        }
        return result
    }

    private func miniStat(_ value: String, _ label: String, _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundColor(color)
            Text(value)
                .font(.rounded(20, .heavy))
                .foregroundColor(.cocoa)
            Text(label)
                .font(.rounded(11, .semibold))
                .foregroundColor(.cocoaSoft)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
    }
}
