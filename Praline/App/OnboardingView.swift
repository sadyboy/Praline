import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: GameStore
    @State private var page = 0
    @State private var bakeryName = ""
    @State private var picked: Set<Int> = [0, 2, 4]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                intro(
                    art: AnyView(MascotView(color: .berry, mood: .happy).frame(height: 220)),
                    title: "Welcome to \(AppInfo.name)",
                    text: "Meet Dot. Together you'll grow a tiny bakery — not with real sweets, but with the healthy things you do every day."
                )
                .tag(0)

                intro(
                    art: AnyView(
                        HStack(spacing: -20) {
                            IslandArt(skill: .logic).frame(width: 130)
                            IslandArt(skill: .memory).frame(width: 130).offset(y: 30)
                            IslandArt(skill: .focus).frame(width: 130)
                        }
                        .frame(height: 220)
                    ),
                    title: "Train on four islands",
                    text: "Logic, memory, focus and numbers. Short puzzles that take five minutes and show how your mind grows."
                )
                .tag(1)

                intro(
                    art: AnyView(
                        CaramelPatternView(seed: 42, hue: 0.08, petals: 5, rings: 6)
                            .frame(height: 220)
                    ),
                    title: "Breathe & stir calm",
                    text: "Guided breathing turns every slow breath into a unique caramel swirl for your gallery."
                )
                .tag(2)

                setup
                    .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            pageDots
                .padding(.bottom, 16)

            Button(page < 3 ? "Next" : "Open my bakery") {
                Haptics.tap()
                if page < 3 {
                    withAnimation { page += 1 }
                } else {
                    let habits = picked.sorted().map { Habit.suggestions[$0] }
                    store.completeOnboarding(name: bakeryName, habits: habits)
                }
            }
            .buttonStyle(CandyButtonStyle(color: .berry))
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .screenBackground()
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { i in
                Capsule()
                    .fill(i == page ? Color.berry : Color.cocoa.opacity(0.15))
                    .frame(width: i == page ? 22 : 8, height: 8)
            }
        }
        .animation(.spring(), value: page)
    }

    private func intro(art: AnyView, title: String, text: String) -> some View {
        VStack(spacing: 24) {
            Spacer()
            art
            Text(title)
                .font(.rounded(30, .heavy))
                .foregroundColor(.cocoa)
                .multilineTextAlignment(.center)
            Text(text)
                .font(.rounded(17))
                .foregroundColor(.cocoaSoft)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }

    private var setup: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Let's set up")
                    .font(.rounded(30, .heavy))
                    .foregroundColor(.cocoa)
                    .padding(.top, 30)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Name your bakery")
                        .font(.rounded(15, .semibold))
                        .foregroundColor(.cocoaSoft)
                    TextField("Sweet Corner", text: $bakeryName)
                        .font(.rounded(18, .semibold))
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                        .submitLabel(.done)
                }

                Text("Pick a few starter habits")
                    .font(.rounded(15, .semibold))
                    .foregroundColor(.cocoaSoft)

                ForEach(Habit.suggestions.indices, id: \.self) { i in
                    let h = Habit.suggestions[i]
                    let on = picked.contains(i)
                    Button {
                        Haptics.tap()
                        if on { picked.remove(i) } else { picked.insert(i) }
                    } label: {
                        HStack(spacing: 12) {
                            IconBadge(icon: h.icon, color: h.category.color, size: 38)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(h.title)
                                    .font(.rounded(16, .semibold))
                                    .foregroundColor(.cocoa)
                                Text("Gives \(h.category.ingredient.name)")
                                    .font(.rounded(12))
                                    .foregroundColor(.cocoaSoft)
                            }
                            Spacer()
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 24))
                                .foregroundColor(on ? .mintGreen : .cocoa.opacity(0.25))
                        }
                        .card(padding: 12)
                    }
                    .buttonStyle(.plain)
                }

                Text("You can add, edit or remove habits anytime.")
                    .font(.rounded(13))
                    .foregroundColor(.cocoaSoft)
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 24)
        }
    }
}
