import SwiftUI

struct HabitDetailView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let habitID: UUID

    @State private var showEdit = false
    @State private var confirmDelete = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        Group {
            if let habit = store.habit(habitID) {
                content(habit)
            } else {
                Text("This habit was removed.")
                    .font(.rounded(16))
                    .foregroundColor(.cocoaSoft)
            }
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ habit: Habit) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 10) {
                    IconBadge(icon: habit.icon, color: habit.category.color, size: 76)
                    Text(habit.title)
                        .font(.rounded(24, .heavy))
                        .foregroundColor(.cocoa)
                        .multilineTextAlignment(.center)
                    Text("\(habit.category.title)  ·  earns \(habit.category.ingredient.name)")
                        .font(.rounded(14, .semibold))
                        .foregroundColor(.cocoaSoft)
                }
                .padding(.top, 10)

                HStack(spacing: 12) {
                    statBox(value: "\(habit.currentStreak)", label: "Current streak", icon: "flame.fill", color: .berry)
                    statBox(value: "\(habit.bestStreak)", label: "Best streak", icon: "rosette", color: .lemon)
                    statBox(value: "\(habit.completions.count)", label: "Total days", icon: "calendar", color: .sky)
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Last 5 weeks", subtitle: "Tap a day to mark it")
                    HStack(spacing: 6) {
                        ForEach(DayKey.days(back: 7, from: Date()), id: \.self) { d in
                            Text(String(DayKey.shortWeekday(d).prefix(1)))
                                .font(.rounded(11, .bold))
                                .foregroundColor(.cocoaSoft)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(DayKey.days(back: 35), id: \.self) { day in
                            let done = habit.isDone(on: day)
                            let today = Calendar.current.isDateInToday(day)
                            Button {
                                store.toggle(habit, on: day)
                            } label: {
                                Text(DayKey.dayNumber(day))
                                    .font(.rounded(12, .bold))
                                    .foregroundColor(done ? .white : .cocoaSoft)
                                    .frame(maxWidth: .infinity)
                                    .aspectRatio(1, contentMode: .fit)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .fill(done ? habit.category.color : Color.cocoa.opacity(0.06))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .stroke(today ? Color.cocoa : Color.clear, lineWidth: 2)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .card()

                HStack(spacing: 12) {
                    Button {
                        showEdit = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    .buttonStyle(CandyButtonStyle(color: .sky))

                    Button {
                        confirmDelete = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    .buttonStyle(CandyButtonStyle(color: .cocoaSoft))
                }
            }
            .padding(20)
        }
        .sheet(isPresented: $showEdit) {
            HabitEditorView(existing: habit)
        }
        .confirmationDialog("Delete this habit?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete habit", role: .destructive) {
                store.deleteHabit(habit.id)
                dismiss()
            }
        } message: {
            Text("Its history will be removed. Ingredients you already earned stay in your pantry.")
        }
    }

    private func statBox(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(color)
            Text(value)
                .font(.rounded(22, .heavy))
                .foregroundColor(.cocoa)
            Text(label)
                .font(.rounded(11, .semibold))
                .foregroundColor(.cocoaSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
    }
}
