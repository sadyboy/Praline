import SwiftUI

struct RecipeBookView: View {
    @EnvironmentObject var store: GameStore
    @State private var selected: Recipe?

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Every recipe is paid for with ingredients you earned by taking care of yourself.")
                    .font(.rounded(14))
                    .foregroundColor(.cocoaSoft)

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Recipe.all) { recipe in
                        RecipeCard(recipe: recipe)
                            .onTapGesture {
                                Haptics.tap()
                                selected = recipe
                            }
                    }
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Recipe Book")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selected) { recipe in
            RecipeDetailSheet(recipe: recipe)
                .presentationDetents([.medium, .large])
        }
    }
}

struct RecipeCard: View {
    @EnvironmentObject var store: GameStore
    let recipe: Recipe

    var body: some View {
        let locked = store.level < recipe.unlockLevel
        let ready = store.canBake(recipe)
        let bakedCount = store.data.baked[recipe.id, default: 0]

        VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                PastryArt(recipe: recipe, locked: locked)
                    .frame(height: 100)
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.cocoaSoft)
                        .padding(6)
                        .background(Circle().fill(Color.white))
                } else if bakedCount > 0 {
                    Text("×\(bakedCount)")
                        .font(.rounded(12, .heavy))
                        .foregroundColor(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.caramel))
                }
            }
            Text(recipe.name)
                .font(.rounded(15, .bold))
                .foregroundColor(.cocoa)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if locked {
                Text("Unlocks at Lv \(recipe.unlockLevel)")
                    .font(.rounded(12))
                    .foregroundColor(.cocoaSoft)
            } else {
                HStack(spacing: 4) {
                    ForEach(recipe.sortedCost) { item in
                        let have = store.count(item.ingredient) >= item.amount
                        HStack(spacing: 2) {
                            Image(systemName: item.ingredient.symbol)
                                .font(.system(size: 9, weight: .bold))
                            Text("\(item.amount)")
                                .font(.rounded(11, .bold))
                        }
                        .foregroundColor(have ? item.ingredient.color : .cocoaSoft.opacity(0.5))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(ready ? Color.mintGreen : Color.clear, lineWidth: 2.5)
        )
    }
}

struct RecipeDetailSheet: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    @State private var pop = false

    var body: some View {
        let locked = store.level < recipe.unlockLevel
        ScrollView {
            VStack(spacing: 16) {
                PastryArt(recipe: recipe, locked: locked)
                    .frame(height: 170)
                    .scaleEffect(pop ? 1.12 : 1)
                    .padding(.top, 24)

                Text(recipe.name)
                    .font(.rounded(26, .heavy))
                    .foregroundColor(.cocoa)
                Text(recipe.blurb)
                    .font(.rounded(15))
                    .foregroundColor(.cocoaSoft)

                VStack(spacing: 10) {
                    ForEach(recipe.sortedCost) { item in
                        let have = store.count(item.ingredient)
                        HStack {
                            IconBadge(icon: item.ingredient.symbol, color: item.ingredient.color, size: 34)
                            Text(item.ingredient.name)
                                .font(.rounded(16, .semibold))
                                .foregroundColor(.cocoa)
                            Spacer()
                            Text("\(have) / \(item.amount)")
                                .font(.rounded(16, .bold))
                                .monospacedDigit()
                                .foregroundColor(have >= item.amount ? .mintGreen : .berry)
                        }
                    }
                }
                .card()

                HStack(spacing: 10) {
                    StatPill(icon: "sparkles", value: "+\(recipe.sugar) sugar", color: .berry)
                    StatPill(icon: "star.fill", value: "+\(recipe.xp) XP", color: .caramel)
                }

                if locked {
                    Text("Reach bakery level \(recipe.unlockLevel) to unlock this recipe.")
                        .font(.rounded(14, .semibold))
                        .foregroundColor(.cocoaSoft)
                } else {
                    Button(store.canBake(recipe) ? "Bake it" : "Not enough ingredients") {
                        guard store.canBake(recipe) else {
                            Haptics.error()
                            return
                        }
                        store.bake(recipe)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { pop = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            withAnimation(.spring()) { pop = false }
                        }
                    }
                    .buttonStyle(CandyButtonStyle(color: store.canBake(recipe) ? .caramel : .cocoaSoft.opacity(0.5)))
                }

                Text("Tip: ingredients come from habits. Check the Habits tab to earn more.")
                    .font(.rounded(12))
                    .foregroundColor(.cocoaSoft)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(Color.cream.ignoresSafeArea())
    }
}

struct DecorShopView: View {
    @EnvironmentObject var store: GameStore
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                StorefrontView(name: store.data.bakeryName,
                               level: store.level,
                               decor: store.data.ownedDecor,
                               awning: store.awningColor,
                               bakedCount: store.totalBaked)
                    .frame(height: 230)
                    .card(padding: 10)

                HStack {
                    Text("Spend sugar to decorate")
                        .font(.rounded(15, .semibold))
                        .foregroundColor(.cocoaSoft)
                    Spacer()
                    StatPill(icon: "sparkles", value: "\(store.data.sugar)", color: .berry)
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    defaultAwningTile
                    ForEach(Decoration.all) { dec in
                        DecorTile(decoration: dec)
                    }
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Decorate")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var defaultAwningTile: some View {
        let active = store.data.activeAwning == "default"
        return VStack(spacing: 8) {
            IconBadge(icon: "rectangle.split.3x1.fill", color: Color(hex: Decoration.defaultAwning), size: 50)
            Text("Berry Awning")
                .font(.rounded(15, .bold))
                .foregroundColor(.cocoa)
            Text("The classic look.")
                .font(.rounded(12))
                .foregroundColor(.cocoaSoft)
            Button(active ? "In use" : "Use") { store.useAwning("default") }
                .buttonStyle(SoftButtonStyle(color: active ? .cocoaSoft : .berry))
                .disabled(active)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
    }
}

struct DecorTile: View {
    @EnvironmentObject var store: GameStore
    let decoration: Decoration

    var body: some View {
        let owned = store.data.ownedDecor.contains(decoration.id)
        let active = store.data.activeAwning == decoration.id
        let tint: Color = decoration.awningColor.map { Color(hex: $0) } ?? .lavender

        VStack(spacing: 8) {
            IconBadge(icon: decoration.icon, color: tint, size: 50)
            Text(decoration.name)
                .font(.rounded(15, .bold))
                .foregroundColor(.cocoa)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(decoration.blurb)
                .font(.rounded(12))
                .foregroundColor(.cocoaSoft)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(height: 32)

            if owned {
                if decoration.isAwning {
                    Button(active ? "In use" : "Use") { store.useAwning(decoration.id) }
                        .buttonStyle(SoftButtonStyle(color: active ? .cocoaSoft : .mintGreen))
                        .disabled(active)
                } else {
                    Label("Owned", systemImage: "checkmark")
                        .font(.rounded(14, .bold))
                        .foregroundColor(.mintGreen)
                        .padding(.vertical, 10)
                }
            } else {
                Button {
                    store.buy(decoration)
                } label: {
                    Label("\(decoration.price)", systemImage: "sparkles")
                }
                .buttonStyle(SoftButtonStyle(color: store.data.sugar >= decoration.price ? .berry : .cocoaSoft))
            }
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
    }
}
