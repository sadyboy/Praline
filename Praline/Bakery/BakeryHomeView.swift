import SwiftUI

struct BakeryHomeView: View {
    @EnvironmentObject var store: GameStore

    private let tips = [
        "Small steps count. One glass of water is still one ingredient.",
        "Missed a day? Streaks restart, your bakery never does.",
        "Try a Slow Melt breath before bed for calmer sleep.",
        "Puzzles work best in short bursts — five minutes is plenty.",
        "Pair a new habit with an old one: read right after brushing teeth.",
        "Log your mood after breathing and notice what changes.",
        "Bake when you have ingredients — fresh recipes unlock as you level up."
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    storefront
                    todayCard
                    pantry
                    actions
                    tipCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .screenBackground()
            .navigationBarHidden(true)
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Hello, night owl"
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting)
                    .font(.rounded(15, .medium))
                    .foregroundColor(.cocoaSoft)
                Text(store.data.bakeryName)
                    .font(.rounded(28, .heavy))
                    .foregroundColor(.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Spacer()
            StatPill(icon: "sparkles", value: "\(store.data.sugar)", color: .berry)
        }
        .padding(.top, 12)
    }

    private var storefront: some View {
        VStack(spacing: 12) {
            StorefrontView(name: store.data.bakeryName,
                           level: store.level,
                           decor: store.data.ownedDecor,
                           awning: store.awningColor,
                           bakedCount: store.totalBaked)
                .frame(height: 250)

            HStack(spacing: 10) {
                Text("Lv \(store.level)")
                    .font(.rounded(15, .heavy))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.caramel))
                ProgressBar(value: store.levelProgress, color: .caramel)
                Text("\(Leveling.xpToNext(for: store.data.xp)) XP")
                    .font(.rounded(12, .semibold))
                    .foregroundColor(.cocoaSoft)
                    .monospacedDigit()
            }
        }
        .card(padding: 12)
    }

    private var todayCard: some View {
        let habitsTotal = store.data.habits.count
        let habitsDone = store.habitsDone(on: Date())
        let breathMin = Int(store.breathSeconds(on: Date()) / 60)
        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Today", subtitle: "Three sweet things to do")
            HStack(spacing: 12) {
                TodayRing(title: "Habits",
                          value: habitsTotal == 0 ? 0 : Double(habitsDone) / Double(habitsTotal),
                          label: "\(habitsDone)/\(habitsTotal)",
                          color: .berry, icon: "checklist") { store.tab = .habits }
                TodayRing(title: "Daily puzzle",
                          value: store.dailyDoneToday ? 1 : 0,
                          label: store.dailyDoneToday ? "Done" : store.dailySkill.skill,
                          color: store.dailySkill.color, icon: store.dailySkill.icon) { store.tab = .brain }
                TodayRing(title: "Breathe",
                          value: min(1, Double(breathMin) / 3),
                          label: "\(breathMin)/3 min",
                          color: .mintGreen, icon: "wind") { store.tab = .breathe }
            }
        }
        .card()
    }

    private var pantry: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Pantry", subtitle: "Ingredients earned from real-life habits")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(Ingredient.allCases) { ing in
                        let n = store.count(ing)
                        VStack(spacing: 6) {
                            JarView(fill: Double(n) / 10, color: ing.color)
                                .frame(width: 46, height: 60)
                                .overlay(
                                    Image(systemName: ing.symbol)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                        .shadow(color: .black.opacity(0.15), radius: 1)
                                        .offset(y: 8)
                                )
                            Text(ing.name)
                                .font(.rounded(11, .semibold))
                                .foregroundColor(.cocoaSoft)
                            Text("\(n)")
                                .font(.rounded(15, .heavy))
                                .foregroundColor(.cocoa)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .card()
    }

    private var actions: some View {
        HStack(spacing: 12) {
            NavigationLink {
                RecipeBookView()
            } label: {
                ActionTile(title: "Recipe Book",
                           subtitle: "\(Recipe.all.filter { store.canBake($0) }.count) ready to bake",
                           icon: "book.closed.fill", color: .caramel)
            }
            NavigationLink {
                DecorShopView()
            } label: {
                ActionTile(title: "Decorate",
                           subtitle: "\(store.data.ownedDecor.count)/\(Decoration.all.count) owned",
                           icon: "paintbrush.pointed.fill", color: .lavender)
            }
        }
        .buttonStyle(.plain)
    }

    private var tipCard: some View {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return HStack(alignment: .top, spacing: 12) {
            MascotView(color: .lemon, mood: .calm, animated: false)
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text("Dot's tip")
                    .font(.rounded(14, .bold))
                    .foregroundColor(.cocoa)
                Text(tips[day % tips.count])
                    .font(.rounded(14))
                    .foregroundColor(.cocoaSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .card(Color(hex: 0xFFF1C9))
    }
}

struct TodayRing: View {
    let title: String
    let value: Double
    let label: String
    let color: Color
    let icon: String
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle().stroke(color.opacity(0.18), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: CGFloat(min(1, max(0, value))))
                        .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: value >= 1 ? "checkmark" : icon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(color)
                }
                .frame(width: 62, height: 62)
                Text(title)
                    .font(.rounded(12, .semibold))
                    .foregroundColor(.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(label)
                    .font(.rounded(11))
                    .foregroundColor(.cocoaSoft)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .animation(.spring(), value: value)
    }
}

struct ActionTile: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            IconBadge(icon: icon, color: color)
            Text(title)
                .font(.rounded(16, .bold))
                .foregroundColor(.cocoa)
            Text(subtitle)
                .font(.rounded(12))
                .foregroundColor(.cocoaSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}
