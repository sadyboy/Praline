import SwiftUI

struct HabitEditorView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss

    let existing: Habit?
    @State private var title: String
    @State private var category: HabitCategory
    @State private var icon: String

    init(existing: Habit?) {
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "")
        _category = State(initialValue: existing?.category ?? .hydration)
        _icon = State(initialValue: existing?.icon ?? HabitCategory.hydration.icon)
    }

    private let catColumns = [GridItem(.adaptive(minimum: 92), spacing: 10)]
    private let iconColumns = [GridItem(.adaptive(minimum: 48), spacing: 10)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    preview

                    field(title: "What will you do?") {
                        TextField("e.g. Stretch for 5 minutes", text: $title)
                            .font(.rounded(17, .semibold))
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                    }

                    field(title: "Category  ·  earns \(category.ingredient.name)") {
                        LazyVGrid(columns: catColumns, spacing: 10) {
                            ForEach(HabitCategory.allCases) { cat in
                                Button {
                                    Haptics.tap()
                                    if icon == category.icon { icon = cat.icon }
                                    category = cat
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: cat.icon)
                                            .font(.system(size: 18, weight: .semibold))
                                        Text(cat.title)
                                            .font(.rounded(12, .semibold))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                    .foregroundColor(category == cat ? .white : cat.color)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(category == cat ? cat.color : cat.color.opacity(0.14))
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    field(title: "Icon") {
                        LazyVGrid(columns: iconColumns, spacing: 10) {
                            ForEach(Habit.iconChoices, id: \.self) { name in
                                Button {
                                    Haptics.tap()
                                    icon = name
                                } label: {
                                    Image(systemName: name)
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundColor(icon == name ? .white : category.color)
                                        .frame(width: 48, height: 48)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(icon == name ? category.color : Color.white)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if existing == nil {
                        field(title: "Or pick an idea") {
                            VStack(spacing: 8) {
                                ForEach(Habit.suggestions, id: \.title) { s in
                                    Button {
                                        Haptics.tap()
                                        title = s.title
                                        category = s.category
                                        icon = s.icon
                                    } label: {
                                        HStack {
                                            Image(systemName: s.icon).foregroundColor(s.category.color)
                                            Text(s.title)
                                                .font(.rounded(15, .medium))
                                                .foregroundColor(.cocoa)
                                            Spacer()
                                            Image(systemName: "plus").foregroundColor(.cocoaSoft)
                                        }
                                        .padding(12)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle(existing == nil ? "New habit" : "Edit habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.cocoaSoft)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .font(.rounded(17, .bold))
                        .foregroundColor(.berry)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var preview: some View {
        HStack(spacing: 14) {
            IconBadge(icon: icon, color: category.color, size: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text(title.isEmpty ? "Your new habit" : title)
                    .font(.rounded(18, .bold))
                    .foregroundColor(.cocoa)
                Label("+1 \(category.ingredient.name) each day", systemImage: category.ingredient.symbol)
                    .font(.rounded(13, .semibold))
                    .foregroundColor(category.ingredient.color)
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    private func field<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.rounded(14, .semibold))
                .foregroundColor(.cocoaSoft)
            content()
        }
    }

    private func save() {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        if var habit = existing {
            habit.title = clean
            habit.category = category
            habit.icon = icon
            store.updateHabit(habit)
        } else {
            store.addHabit(Habit(title: clean, icon: icon, category: category))
        }
        Haptics.success()
        dismiss()
    }
}
