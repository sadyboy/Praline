import SwiftUI

// MARK: - Dates

enum DayKey {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func key(_ date: Date = Date()) -> String {
        formatter.string(from: date)
    }

    static func date(_ key: String) -> Date? {
        formatter.date(from: key)
    }

    /// Returns `count` days ending with `date` (oldest first).
    static func days(back count: Int, from date: Date = Date()) -> [Date] {
        (0..<count).reversed().compactMap { offset in
            Calendar.current.date(byAdding: .day, value: -offset, to: date)
        }
    }

    static func shortWeekday(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "EEE"
        return f.string(from: date)
    }

    static func dayNumber(_ date: Date) -> String {
        String(Calendar.current.component(.day, from: date))
    }
}

// MARK: - Leveling

enum Leveling {
    static func start(of level: Int) -> Int { 25 * (level - 1) * level }

    static func level(for xp: Int) -> Int {
        var l = 1
        while start(of: l + 1) <= xp { l += 1 }
        return l
    }

    static func progress(for xp: Int) -> Double {
        let l = level(for: xp)
        let a = start(of: l)
        let b = start(of: l + 1)
        return Double(xp - a) / Double(max(1, b - a))
    }

    static func xpToNext(for xp: Int) -> Int {
        start(of: level(for: xp) + 1) - xp
    }
}

// MARK: - Ingredients

enum Ingredient: String, Codable, CaseIterable, Identifiable {
    case flour, sugar, butter, cocoa, berries, vanilla, honey, nuts

    var id: String { rawValue }
    var name: String { rawValue.capitalized }

    var color: Color {
        switch self {
        case .flour: return Color(hex: 0xE3CFB4)
        case .sugar: return Color(hex: 0xF4A9BF)
        case .butter: return Color(hex: 0xFFD866)
        case .cocoa: return Color(hex: 0x8B5A3C)
        case .berries: return Color(hex: 0xE85D7A)
        case .vanilla: return Color(hex: 0xC9B37A)
        case .honey: return Color(hex: 0xF2A93B)
        case .nuts: return Color(hex: 0xB9814F)
        }
    }

    var symbol: String {
        switch self {
        case .flour: return "cloud.fill"
        case .sugar: return "sparkles"
        case .butter: return "square.fill"
        case .cocoa: return "circle.hexagongrid.fill"
        case .berries: return "heart.fill"
        case .vanilla: return "leaf.fill"
        case .honey: return "drop.fill"
        case .nuts: return "seal.fill"
        }
    }

    var source: String {
        switch self {
        case .flour: return "Nutrition habits"
        case .sugar: return "Hydration habits & puzzles"
        case .butter: return "Other habits"
        case .cocoa: return "Mindfulness habits & puzzles"
        case .berries: return "Movement habits"
        case .vanilla: return "Sleep habits & breathing"
        case .honey: return "Kindness habits"
        case .nuts: return "Learning habits & puzzles"
        }
    }
}

// MARK: - Habits

enum HabitCategory: String, Codable, CaseIterable, Identifiable {
    case hydration, sleep, movement, mind, learning, nutrition, kindness, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hydration: return "Hydration"
        case .sleep: return "Sleep"
        case .movement: return "Movement"
        case .mind: return "Mindfulness"
        case .learning: return "Learning"
        case .nutrition: return "Nutrition"
        case .kindness: return "Kindness"
        case .other: return "Other"
        }
    }

    var ingredient: Ingredient {
        switch self {
        case .hydration: return .sugar
        case .sleep: return .vanilla
        case .movement: return .berries
        case .mind: return .cocoa
        case .learning: return .nuts
        case .nutrition: return .flour
        case .kindness: return .honey
        case .other: return .butter
        }
    }

    var color: Color {
        switch self {
        case .hydration: return .sky
        case .sleep: return .lavender
        case .movement: return .berry
        case .mind: return .mintGreen
        case .learning: return .caramel
        case .nutrition: return .leaf
        case .kindness: return .lemon
        case .other: return .cocoaSoft
        }
    }

    var icon: String {
        switch self {
        case .hydration: return "drop.fill"
        case .sleep: return "moon.stars.fill"
        case .movement: return "figure.walk"
        case .mind: return "brain.head.profile"
        case .learning: return "book.fill"
        case .nutrition: return "carrot.fill"
        case .kindness: return "heart.fill"
        case .other: return "star.fill"
        }
    }
}

struct Habit: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var icon: String
    var category: HabitCategory
    var completions: Set<String> = []
    var createdAt = Date()

    func isDone(on date: Date) -> Bool {
        completions.contains(DayKey.key(date))
    }

    var currentStreak: Int {
        let cal = Calendar.current
        var day = Date()
        if !isDone(on: day) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while isDone(on: day) {
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    var bestStreak: Int {
        let dates = completions.compactMap { DayKey.date($0) }.sorted()
        guard !dates.isEmpty else { return 0 }
        var best = 1
        var current = 1
        for i in 1..<dates.count {
            let diff = Calendar.current.dateComponents([.day], from: dates[i - 1], to: dates[i]).day ?? 0
            if diff == 1 {
                current += 1
            } else if diff > 1 {
                current = 1
            }
            best = max(best, current)
        }
        return best
    }

    static let suggestions: [Habit] = [
        Habit(title: "Drink 8 glasses of water", icon: "drop.fill", category: .hydration),
        Habit(title: "In bed before 11 pm", icon: "moon.stars.fill", category: .sleep),
        Habit(title: "Walk 6,000 steps", icon: "figure.walk", category: .movement),
        Habit(title: "Meditate for 5 minutes", icon: "brain.head.profile", category: .mind),
        Habit(title: "Read 10 pages", icon: "book.fill", category: .learning),
        Habit(title: "Eat a fruit or veggie", icon: "carrot.fill", category: .nutrition),
        Habit(title: "Say something kind", icon: "heart.fill", category: .kindness),
        Habit(title: "One hour without phone", icon: "iphone.slash", category: .other)
    ]

    static let iconChoices: [String] = [
        "drop.fill", "moon.stars.fill", "figure.walk", "figure.run", "bicycle",
        "brain.head.profile", "book.fill", "pencil", "carrot.fill", "leaf.fill",
        "heart.fill", "hands.sparkles.fill", "sun.max.fill", "bed.double.fill", "music.note",
        "paintbrush.fill", "iphone.slash", "cup.and.saucer.fill", "star.fill", "checkmark.seal.fill"
    ]
}

// MARK: - Recipes

struct CostItem: Identifiable {
    let ingredient: Ingredient
    let amount: Int
    var id: String { ingredient.rawValue }
}

enum PastryStyle: String {
    case bun, muffin, cookie, tart, cake, roll
}

struct Recipe: Identifiable, Hashable {
    let id: String
    let name: String
    let blurb: String
    let style: PastryStyle
    let tint: UInt32
    let accent: UInt32
    let cost: [Ingredient: Int]
    let sugar: Int
    let xp: Int
    let unlockLevel: Int

    var sortedCost: [CostItem] {
        Ingredient.allCases.compactMap { ing in
            guard let n = cost[ing] else { return nil }
            return CostItem(ingredient: ing, amount: n)
        }
    }

    static func find(_ id: String) -> Recipe? { all.first { $0.id == id } }

    static let all: [Recipe] = [
        Recipe(id: "cloud_bun", name: "Cloud Bun", blurb: "Soft as a good night's sleep.",
               style: .bun, tint: 0xF1D3A8, accent: 0xFFFFFF,
               cost: [.flour: 2, .sugar: 1], sugar: 8, xp: 10, unlockLevel: 1),
        Recipe(id: "sunrise_muffin", name: "Sunrise Muffin", blurb: "Baked from morning walks.",
               style: .muffin, tint: 0xE85D7A, accent: 0xF7C548,
               cost: [.flour: 2, .berries: 2], sugar: 12, xp: 14, unlockLevel: 1),
        Recipe(id: "study_cookie", name: "Study Cookie", blurb: "Every page you read adds a chip.",
               style: .cookie, tint: 0xD9A066, accent: 0x5A3524,
               cost: [.nuts: 2, .butter: 1, .flour: 1], sugar: 12, xp: 14, unlockLevel: 1),
        Recipe(id: "dream_roll", name: "Dream Roll", blurb: "Rolled up with quiet evenings.",
               style: .roll, tint: 0xF3E3B0, accent: 0x9F85E8,
               cost: [.vanilla: 2, .butter: 2, .flour: 1], sugar: 15, xp: 18, unlockLevel: 2),
        Recipe(id: "focus_fudge", name: "Focus Fudge Cake", blurb: "Dense, calm and concentrated.",
               style: .cake, tint: 0x6B3E2A, accent: 0xF4A9BF,
               cost: [.cocoa: 3, .sugar: 2], sugar: 16, xp: 18, unlockLevel: 2),
        Recipe(id: "honey_swirl", name: "Honey Swirl", blurb: "Kindness, spiralled and glazed.",
               style: .roll, tint: 0xF2A93B, accent: 0xFFF1C9,
               cost: [.honey: 2, .flour: 2, .butter: 1], sugar: 18, xp: 20, unlockLevel: 3),
        Recipe(id: "berry_tart", name: "Berry Tart", blurb: "A tray of tiny victories.",
               style: .tart, tint: 0xE3B77F, accent: 0xE85D7A,
               cost: [.berries: 3, .honey: 1, .butter: 2], sugar: 22, xp: 24, unlockLevel: 3),
        Recipe(id: "brave_brownie", name: "Brave Brownie", blurb: "For the days you kept going.",
               style: .cake, tint: 0x4A2E24, accent: 0xB9814F,
               cost: [.cocoa: 3, .nuts: 2, .butter: 1], sugar: 24, xp: 26, unlockLevel: 4),
        Recipe(id: "calm_custard", name: "Calm Custard Tart", blurb: "Smooth like a slow exhale.",
               style: .tart, tint: 0xE3B77F, accent: 0xFFE08A,
               cost: [.vanilla: 3, .sugar: 2, .butter: 2], sugar: 26, xp: 28, unlockLevel: 4),
        Recipe(id: "celebration_cake", name: "Celebration Cake", blurb: "Proof of a month well lived.",
               style: .cake, tint: 0xF4A9BF, accent: 0xFFFFFF,
               cost: [.flour: 3, .sugar: 3, .berries: 2, .vanilla: 2], sugar: 40, xp: 45, unlockLevel: 5),
        Recipe(id: "grand_tower", name: "Grand Praline Tower", blurb: "The masterpiece of a balanced life.",
               style: .cake, tint: 0xB9814F, accent: 0xF7C548,
               cost: [.nuts: 3, .honey: 3, .cocoa: 3, .sugar: 3, .vanilla: 2], sugar: 70, xp: 80, unlockLevel: 6)
    ]
}

// MARK: - Bakery decorations

struct Decoration: Identifiable, Hashable {
    let id: String
    let name: String
    let blurb: String
    let icon: String
    let price: Int
    var awningColor: UInt32? = nil

    var isAwning: Bool { awningColor != nil }

    static func find(_ id: String) -> Decoration? { all.first { $0.id == id } }

    static let defaultAwning: UInt32 = 0xE85D7A

    static let all: [Decoration] = [
        Decoration(id: "plants", name: "Potted Plants", blurb: "Two leafy friends by the door.", icon: "leaf.fill", price: 30),
        Decoration(id: "flowerbox", name: "Flower Box", blurb: "Blooms under the window.", icon: "camera.macro", price: 45),
        Decoration(id: "lights", name: "Fairy Lights", blurb: "A warm glow along the awning.", icon: "lightbulb.fill", price: 50),
        Decoration(id: "bench", name: "Garden Bench", blurb: "A spot for neighbours to sit.", icon: "chair.lounge.fill", price: 60),
        Decoration(id: "balloons", name: "Balloons", blurb: "Every day is a small party.", icon: "balloon.2.fill", price: 70),
        Decoration(id: "chimney", name: "Cozy Chimney", blurb: "Smells like fresh baking.", icon: "smoke.fill", price: 80),
        Decoration(id: "goldsign", name: "Golden Sign", blurb: "Your name, in shiny letters.", icon: "seal.fill", price: 120),
        Decoration(id: "awning_mint", name: "Mint Awning", blurb: "Fresh and cool stripes.", icon: "rectangle.split.3x1.fill", price: 40, awningColor: 0x4FBF9A),
        Decoration(id: "awning_lavender", name: "Lavender Awning", blurb: "Dreamy evening stripes.", icon: "rectangle.split.3x1.fill", price: 40, awningColor: 0x9F85E8),
        Decoration(id: "awning_sky", name: "Sky Awning", blurb: "Clear-day stripes.", icon: "rectangle.split.3x1.fill", price: 40, awningColor: 0x6FA8F2)
    ]
}

// MARK: - Brain islands

enum BrainSkill: String, Codable, CaseIterable, Identifiable {
    case logic, memory, focus, numbers

    var id: String { rawValue }
    static let levelCount = 12

    var island: String {
        switch self {
        case .logic: return "Nougat Peaks"
        case .memory: return "Meringue Isle"
        case .focus: return "Jelly Reef"
        case .numbers: return "Toffee Cove"
        }
    }

    var skill: String {
        switch self {
        case .logic: return "Logic"
        case .memory: return "Memory"
        case .focus: return "Focus"
        case .numbers: return "Numbers"
        }
    }

    var gameName: String {
        switch self {
        case .logic: return "Next in Line"
        case .memory: return "Pair Up"
        case .focus: return "Odd Jelly Out"
        case .numbers: return "Quick Sums"
        }
    }

    var rules: String {
        switch self {
        case .logic: return "Spot the rule behind each number sequence and pick what comes next. 8 questions."
        case .memory: return "Flip two cards at a time and find every matching pair in as few moves as possible."
        case .focus: return "One jelly is a slightly different shade. Tap it quickly. 10 rounds, it gets harder."
        case .numbers: return "Solve as many sums as you can before the timer runs out. Wrong answers cost points."
        }
    }

    var color: Color {
        switch self {
        case .logic: return .lavender
        case .memory: return .sky
        case .focus: return .mintGreen
        case .numbers: return .caramel
        }
    }

    var icon: String {
        switch self {
        case .logic: return "puzzlepiece.fill"
        case .memory: return "square.grid.2x2.fill"
        case .focus: return "scope"
        case .numbers: return "function"
        }
    }

    var seed: UInt64 {
        switch self {
        case .logic: return 11
        case .memory: return 23
        case .focus: return 37
        case .numbers: return 51
        }
    }
}

struct PuzzleLog: Codable {
    var date: Date
    var skill: BrainSkill
    var level: Int
    var score: Int
}

// MARK: - Breathing

enum BreathPhase: String {
    case inhale, hold, exhale, rest

    var label: String {
        switch self {
        case .inhale: return "Breathe in"
        case .hold: return "Hold"
        case .exhale: return "Breathe out"
        case .rest: return "Rest"
        }
    }
}

struct BreathStep {
    let phase: BreathPhase
    let seconds: Double
}

enum BreathPractice: String, Codable, CaseIterable, Identifiable {
    case box, slowMelt, steadyStir, quickFizz

    var id: String { rawValue }

    var name: String {
        switch self {
        case .box: return "Box Caramel"
        case .slowMelt: return "Slow Melt"
        case .steadyStir: return "Steady Stir"
        case .quickFizz: return "Quick Fizz"
        }
    }

    var subtitle: String {
        switch self {
        case .box: return "4 · 4 · 4 · 4  —  clear & steady"
        case .slowMelt: return "4 · 7 · 8  —  unwind before sleep"
        case .steadyStir: return "5 · 5  —  calm, balanced rhythm"
        case .quickFizz: return "3 · 3  —  gentle wake-up"
        }
    }

    var steps: [BreathStep] {
        switch self {
        case .box:
            return [BreathStep(phase: .inhale, seconds: 4), BreathStep(phase: .hold, seconds: 4),
                    BreathStep(phase: .exhale, seconds: 4), BreathStep(phase: .rest, seconds: 4)]
        case .slowMelt:
            return [BreathStep(phase: .inhale, seconds: 4), BreathStep(phase: .hold, seconds: 7),
                    BreathStep(phase: .exhale, seconds: 8)]
        case .steadyStir:
            return [BreathStep(phase: .inhale, seconds: 5), BreathStep(phase: .exhale, seconds: 5)]
        case .quickFizz:
            return [BreathStep(phase: .inhale, seconds: 3), BreathStep(phase: .exhale, seconds: 3)]
        }
    }

    var cycleLength: Double { steps.reduce(0) { $0 + $1.seconds } }

    var hue: Double {
        switch self {
        case .box: return 0.08
        case .slowMelt: return 0.74
        case .steadyStir: return 0.43
        case .quickFizz: return 0.13
        }
    }

    var color: Color { Color(hue: hue, saturation: 0.55, brightness: 0.9) }

    var icon: String {
        switch self {
        case .box: return "square"
        case .slowMelt: return "moon.zzz.fill"
        case .steadyStir: return "water.waves"
        case .quickFizz: return "bolt.fill"
        }
    }
}

struct BreathLog: Codable {
    var date: Date
    var practice: BreathPractice
    var seconds: Double
}

struct CaramelArt: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var seed: UInt64
    var hue: Double
    var petals: Int
    var rings: Int
    var practice: BreathPractice
    var seconds: Double
}

struct MoodEntry: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    var mood: Int
    var note: String
}

enum MoodScale {
    static let labels = ["Low", "Meh", "Okay", "Good", "Great"]
    static let colors: [Color] = [.lavender, .sky, .lemon, .mintGreen, .berry]

    static func label(_ mood: Int) -> String { labels[max(0, min(4, mood - 1))] }
    static func color(_ mood: Int) -> Color { colors[max(0, min(4, mood - 1))] }

    static func mascotMood(_ mood: Int) -> MascotMood {
        switch mood {
        case 1: return .sad
        case 2: return .sleepy
        case 3: return .calm
        case 4: return .happy
        default: return .wow
        }
    }
}

// MARK: - Settings & save file

struct AppSettings: Codable {
    var haptics = true
    var reminderOn = false
    var reminderHour = 19
    var reminderMinute = 0
}

struct SaveData: Codable {
    var onboarded = false
    var bakeryName = "Sweet Corner"
    var sugar = 20
    var xp = 0
    var pantry: [String: Int] = [:]
    var habits: [Habit] = []
    var rewardedHabitDays: Set<String> = []
    var baked: [String: Int] = [:]
    var ownedDecor: Set<String> = []
    var activeAwning = "default"
    var brainCleared: [String: Int] = [:]
    var brainStars: [String: Int] = [:]
    var puzzleLogs: [PuzzleLog] = []
    var dailyDone: Set<String> = []
    var breathLogs: [BreathLog] = []
    var arts: [CaramelArt] = []
    var moods: [MoodEntry] = []
    var unlockedAchievements: Set<String> = []
    var settings = AppSettings()
}
