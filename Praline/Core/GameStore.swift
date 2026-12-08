import SwiftUI

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
}

enum AppTab: Hashable {
    case bakery, habits, brain, breathe, profile
}

struct Achievement: Identifiable {
    let id: String
    let title: String
    let detail: String
    let icon: String
    let color: Color
    let isMet: (SaveData) -> Bool
}

struct PuzzleReward {
    let stars: Int
    let sugar: Int
    let xp: Int
    let ingredient: Ingredient?
    let newBest: Bool
    let dailyBonus: Bool
}

final class GameStore: ObservableObject {
    @Published var data: SaveData {
        didSet { persist() }
    }
    @Published var tab: AppTab = .bakery
    @Published var toast: Toast?

    private static var fileURL: URL {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("praline-save.json")
    }

    init() {
        if let raw = try? Data(contentsOf: Self.fileURL),
           let decoded = try? JSONDecoder().decode(SaveData.self, from: raw) {
            data = decoded
        } else {
            data = SaveData()
        }
        Haptics.enabled = data.settings.haptics
    }

    private func persist() {
        do {
            let raw = try JSONEncoder().encode(data)
            try raw.write(to: Self.fileURL, options: .atomic)
        } catch {
            print("Save failed: \(error)")
        }
    }

    // MARK: Toasts

    func show(_ toast: Toast) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { self.toast = toast }
        let id = toast.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            guard let self, self.toast?.id == id else { return }
            withAnimation(.easeOut(duration: 0.25)) { self.toast = nil }
        }
    }

    // MARK: Onboarding & reset

    func completeOnboarding(name: String, habits: [Habit]) {
        var d = data
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        d.bakeryName = trimmed.isEmpty ? "Sweet Corner" : trimmed
        d.habits = habits
        d.pantry = [Ingredient.flour.rawValue: 2, Ingredient.sugar.rawValue: 1]
        d.onboarded = true
        data = d
        Haptics.success()
    }

    func resetAll() {
        Reminders.cancel()
        data = SaveData()
        tab = .bakery
    }

    // MARK: Economy

    var level: Int { Leveling.level(for: data.xp) }
    var levelProgress: Double { Leveling.progress(for: data.xp) }

    func count(_ ingredient: Ingredient) -> Int {
        data.pantry[ingredient.rawValue, default: 0]
    }

    func reward(sugar: Int = 0, xp: Int = 0, ingredients: [Ingredient: Int] = [:]) {
        let before = level
        var d = data
        d.sugar += sugar
        d.xp += xp
        for (ing, n) in ingredients {
            d.pantry[ing.rawValue, default: 0] += n
        }
        data = d
        if level > before {
            Haptics.success()
            show(Toast(title: "Bakery level \(level)!",
                       subtitle: "Your shop grew. Check the recipe book.",
                       icon: "crown.fill", color: .lemon))
        }
        checkAchievements()
    }

    // MARK: Habits

    func addHabit(_ habit: Habit) {
        data.habits.append(habit)
    }

    func updateHabit(_ habit: Habit) {
        guard let i = data.habits.firstIndex(where: { $0.id == habit.id }) else { return }
        data.habits[i] = habit
    }

    func deleteHabit(_ id: UUID) {
        data.habits.removeAll { $0.id == id }
    }

    func habit(_ id: UUID) -> Habit? {
        data.habits.first { $0.id == id }
    }

    func toggle(_ habit: Habit, on date: Date = Date()) {
        guard let i = data.habits.firstIndex(where: { $0.id == habit.id }) else { return }
        let key = DayKey.key(date)
        let rewardKey = habit.id.uuidString + "|" + key
        var d = data

        if d.habits[i].completions.contains(key) {
            d.habits[i].completions.remove(key)
            data = d
            Haptics.tap()
            return
        }

        d.habits[i].completions.insert(key)
        let firstTime = !d.rewardedHabitDays.contains(rewardKey)
        if firstTime { d.rewardedHabitDays.insert(rewardKey) }
        data = d
        Haptics.success()

        // Ingredients are only awarded for today and the two previous days,
        // so back-filling old history can't be used to farm rewards.
        let daysAgo = Calendar.current.dateComponents([.day],
                                                      from: Calendar.current.startOfDay(for: date),
                                                      to: Calendar.current.startOfDay(for: Date())).day ?? 0
        guard firstTime, daysAgo <= 2 else { return }
        let ing = habit.category.ingredient
        reward(sugar: 2, xp: 5, ingredients: [ing: 1])
        show(Toast(title: "+1 \(ing.name)",
                   subtitle: "\(habit.title) went into your pantry",
                   icon: ing.symbol, color: habit.category.color))

        let streak = data.habits[i].currentStreak
        if streak > 0 && streak % 7 == 0 && Calendar.current.isDateInToday(date) {
            reward(sugar: 15, xp: 20, ingredients: [ing: 2])
            show(Toast(title: "\(streak)-day streak!",
                       subtitle: "Bonus: +2 \(ing.name), +15 sugar",
                       icon: "flame.fill", color: .berry))
        }
    }

    func habitsDone(on date: Date) -> Int {
        data.habits.filter { $0.isDone(on: date) }.count
    }

    var totalHabitChecks: Int {
        data.habits.reduce(0) { $0 + $1.completions.count }
    }

    var bestStreak: Int {
        data.habits.map(\.bestStreak).max() ?? 0
    }

    // MARK: Recipes

    func canBake(_ recipe: Recipe) -> Bool {
        level >= recipe.unlockLevel && recipe.cost.allSatisfy { count($0.key) >= $0.value }
    }

    func bake(_ recipe: Recipe) {
        guard canBake(recipe) else {
            Haptics.error()
            return
        }
        var d = data
        for (ing, n) in recipe.cost {
            d.pantry[ing.rawValue, default: 0] -= n
        }
        d.baked[recipe.id, default: 0] += 1
        data = d
        reward(sugar: recipe.sugar, xp: recipe.xp)
        Haptics.success()
        show(Toast(title: "\(recipe.name) is ready!",
                   subtitle: "+\(recipe.sugar) sugar  ·  +\(recipe.xp) XP",
                   icon: "birthday.cake.fill", color: .caramel))
    }

    var totalBaked: Int { data.baked.values.reduce(0, +) }

    // MARK: Decorations

    @discardableResult
    func buy(_ decoration: Decoration) -> Bool {
        guard !data.ownedDecor.contains(decoration.id), data.sugar >= decoration.price else {
            Haptics.error()
            return false
        }
        var d = data
        d.sugar -= decoration.price
        d.ownedDecor.insert(decoration.id)
        if decoration.isAwning { d.activeAwning = decoration.id }
        data = d
        Haptics.success()
        show(Toast(title: "\(decoration.name) added",
                   subtitle: "Your bakery looks even sweeter.",
                   icon: decoration.icon, color: .mintGreen))
        checkAchievements()
        return true
    }

    func useAwning(_ id: String) {
        data.activeAwning = id
        Haptics.tap()
    }

    var awningColor: Color {
        if let dec = Decoration.find(data.activeAwning), let hex = dec.awningColor {
            return Color(hex: hex)
        }
        return Color(hex: Decoration.defaultAwning)
    }

    // MARK: Brain

    func cleared(_ skill: BrainSkill) -> Int {
        data.brainCleared[skill.rawValue, default: 0]
    }

    func stars(_ skill: BrainSkill, level: Int) -> Int {
        data.brainStars["\(skill.rawValue)-\(level)", default: 0]
    }

    func totalStars(_ skill: BrainSkill) -> Int {
        (1...BrainSkill.levelCount).reduce(0) { $0 + stars(skill, level: $1) }
    }

    func rating(_ skill: BrainSkill) -> Int {
        let scores = data.puzzleLogs.filter { $0.skill == skill }.suffix(10).map(\.score)
        guard !scores.isEmpty else { return 0 }
        return scores.reduce(0, +) / scores.count
    }

    static func stars(for score: Int) -> Int {
        if score >= 90 { return 3 }
        if score >= 70 { return 2 }
        if score >= 40 { return 1 }
        return 0
    }

    var dailySkill: BrainSkill {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return BrainSkill.allCases[day % BrainSkill.allCases.count]
    }

    var dailyDoneToday: Bool {
        data.dailyDone.contains(DayKey.key())
    }

    func nextLevel(_ skill: BrainSkill) -> Int {
        min(BrainSkill.levelCount, cleared(skill) + 1)
    }

    @discardableResult
    func recordPuzzle(skill: BrainSkill, level: Int, score: Int, daily: Bool) -> PuzzleReward {
        let earned = GameStore.stars(for: score)
        var d = data
        d.puzzleLogs.append(PuzzleLog(date: Date(), skill: skill, level: level, score: score))
        if d.puzzleLogs.count > 600 {
            d.puzzleLogs.removeFirst(d.puzzleLogs.count - 600)
        }

        let key = "\(skill.rawValue)-\(level)"
        let previous = d.brainStars[key, default: 0]
        let newBest = earned > previous
        if newBest { d.brainStars[key] = earned }
        if earned > 0 && level > d.brainCleared[skill.rawValue, default: 0] {
            d.brainCleared[skill.rawValue] = level
        }

        var sugar = earned * 3 + (newBest ? (earned - previous) * 4 : 0)
        var xp = 4 + earned * 4
        var dailyBonus = false
        if daily && earned > 0 && !d.dailyDone.contains(DayKey.key()) {
            d.dailyDone.insert(DayKey.key())
            sugar += 20
            xp += 15
            dailyBonus = true
        }
        data = d

        var ingredient: Ingredient? = nil
        var bag: [Ingredient: Int] = [:]
        if earned > 0 {
            let pool: [Ingredient] = [.cocoa, .nuts, .sugar, .vanilla]
            ingredient = pool.randomElement()
            if let ingredient { bag[ingredient] = 1 }
        }
        reward(sugar: sugar, xp: xp, ingredients: bag)

        return PuzzleReward(stars: earned, sugar: sugar, xp: xp,
                            ingredient: ingredient, newBest: newBest, dailyBonus: dailyBonus)
    }

    func puzzles(on date: Date) -> Int {
        data.puzzleLogs.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.count
    }

    // MARK: Breathing & mood

    func recordBreath(practice: BreathPractice, seconds: Double, cycles: Int, seed: UInt64? = nil, petals: Int? = nil) -> CaramelArt {
        var hue = practice.hue + Double.random(in: -0.03...0.03)
        if hue < 0 { hue += 1 }
        hue = hue.truncatingRemainder(dividingBy: 1)

        let art = CaramelArt(seed: seed ?? UInt64.random(in: 1...UInt64.max),
                             hue: hue,
                             petals: petals ?? Int.random(in: 3...7),
                             rings: max(2, min(9, cycles)),
                             practice: practice,
                             seconds: seconds)
        var d = data
        d.arts.insert(art, at: 0)
        d.breathLogs.append(BreathLog(date: Date(), practice: practice, seconds: seconds))
        data = d

        let minutes = max(1, Int((seconds / 60).rounded()))
        reward(sugar: 3 * minutes, xp: 6 * minutes, ingredients: [.vanilla: 1])
        return art
    }

    func deleteArt(_ art: CaramelArt) {
        data.arts.removeAll { $0.id == art.id }
    }

    func breathSeconds(on date: Date) -> Double {
        data.breathLogs
            .filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
            .reduce(0) { $0 + $1.seconds }
    }

    var breathMinutesTotal: Int {
        Int(data.breathLogs.reduce(0) { $0 + $1.seconds } / 60)
    }

    func addMood(_ mood: Int, note: String) {
        let firstToday = !data.moods.contains { Calendar.current.isDateInToday($0.date) }
        data.moods.insert(MoodEntry(mood: mood, note: note), at: 0)
        Haptics.success()
        if firstToday {
            reward(sugar: 3, xp: 4)
        } else {
            checkAchievements()
        }
    }

    func deleteMood(_ id: UUID) {
        data.moods.removeAll { $0.id == id }
    }

    // MARK: Settings

    func setHaptics(_ on: Bool) {
        data.settings.haptics = on
        Haptics.enabled = on
    }

    // MARK: Achievements

    static let achievements: [Achievement] = [
        Achievement(id: "first_check", title: "First Ingredient", detail: "Complete a habit for the first time.",
                    icon: "checkmark.circle.fill", color: .mintGreen) { d in
            d.habits.contains { !$0.completions.isEmpty }
        },
        Achievement(id: "streak_7", title: "Sweet Week", detail: "Keep any habit for 7 days in a row.",
                    icon: "flame.fill", color: .berry) { d in
            d.habits.contains { $0.bestStreak >= 7 }
        },
        Achievement(id: "baker_5", title: "Little Baker", detail: "Bake 5 recipes.",
                    icon: "birthday.cake.fill", color: .caramel) { d in
            d.baked.values.reduce(0, +) >= 5
        },
        Achievement(id: "baker_all", title: "Master Pâtissier", detail: "Bake every recipe at least once.",
                    icon: "crown.fill", color: .lemon) { d in
            Recipe.all.allSatisfy { d.baked[$0.id, default: 0] > 0 }
        },
        Achievement(id: "island_hopper", title: "Island Hopper", detail: "Clear a level on all four islands.",
                    icon: "map.fill", color: .sky) { d in
            BrainSkill.allCases.allSatisfy { d.brainCleared[$0.rawValue, default: 0] >= 1 }
        },
        Achievement(id: "puzzles_30", title: "Sharp as Sugar", detail: "Play 30 puzzles.",
                    icon: "brain.head.profile", color: .lavender) { d in
            d.puzzleLogs.count >= 30
        },
        Achievement(id: "stars_10", title: "Starry Sprinkles", detail: "Earn 3 stars on 10 levels.",
                    icon: "star.fill", color: .lemon) { d in
            d.brainStars.values.filter { $0 >= 3 }.count >= 10
        },
        Achievement(id: "breath_10", title: "Caramel Calm", detail: "Finish 10 breathing sessions.",
                    icon: "wind", color: .mintGreen) { d in
            d.breathLogs.count >= 10
        },
        Achievement(id: "swirls_5", title: "Swirl Collector", detail: "Collect 5 caramel swirls.",
                    icon: "sparkles", color: .caramel) { d in
            d.arts.count >= 5
        },
        Achievement(id: "mood_7", title: "Feelings Diary", detail: "Log your mood 7 times.",
                    icon: "face.smiling", color: .sky) { d in
            d.moods.count >= 7
        },
        Achievement(id: "level_5", title: "Bakery Owner", detail: "Reach bakery level 5.",
                    icon: "house.fill", color: .berry) { d in
            Leveling.level(for: d.xp) >= 5
        },
        Achievement(id: "decor_3", title: "Interior Designer", detail: "Buy 3 bakery decorations.",
                    icon: "paintbrush.fill", color: .lavender) { d in
            d.ownedDecor.count >= 3
        }
    ]

    func checkAchievements() {
        var d = data
        var fresh: [Achievement] = []
        for a in GameStore.achievements where !d.unlockedAchievements.contains(a.id) && a.isMet(d) {
            d.unlockedAchievements.insert(a.id)
            d.sugar += 10
            fresh.append(a)
        }
        guard !fresh.isEmpty else { return }
        data = d
        if let a = fresh.last {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.show(Toast(title: "Achievement: \(a.title)",
                                 subtitle: "\(a.detail)  +10 sugar",
                                 icon: a.icon, color: a.color))
            }
        }
    }
}
