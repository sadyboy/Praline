import SwiftUI

struct HabitsView: View {
    @EnvironmentObject var store: GameStore
    @State private var selectedDate = Date()
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    weekStrip
                    summary
                    if store.data.habits.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 12) {
                            ForEach(store.data.habits) { habit in
                                NavigationLink(value: habit.id) {
                                    HabitRow(habit: habit, date: selectedDate)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Button {
                        showAdd = true
                    } label: {
                        Label("New habit", systemImage: "plus")
                    }
                    .buttonStyle(CandyButtonStyle(color: .berry))
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .screenBackground()
            .navigationTitle("Habits")
            .navigationDestination(for: UUID.self) { id in
                HabitDetailView(habitID: id)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.berry)
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                HabitEditorView(existing: nil)
            }
        }
    }

    private var weekStrip: some View {
        HStack(spacing: 6) {
            ForEach(DayKey.days(back: 7), id: \.self) { day in
                let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDate)
                let done = store.habitsDone(on: day)
                let total = max(1, store.data.habits.count)
                Button {
                    Haptics.tap()
                    selectedDate = day
                } label: {
                    VStack(spacing: 6) {
                        Text(DayKey.shortWeekday(day))
                            .font(.rounded(11, .semibold))
                            .foregroundColor(isSelected ? .white : .cocoaSoft)
                        Text(DayKey.dayNumber(day))
                            .font(.rounded(17, .heavy))
                            .foregroundColor(isSelected ? .white : .cocoa)
                        Circle()
                            .fill(done == 0 ? Color.clear : (done >= total ? Color.mintGreen : Color.lemon))
                            .frame(width: 6, height: 6)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(isSelected ? Color.berry : Color.white)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var summary: some View {
        let done = store.habitsDone(on: selectedDate)
        let total = store.data.habits.count
        let isToday = Calendar.current.isDateInToday(selectedDate)
        let mood: MascotMood = total > 0 && done == total ? .wow : (done > 0 ? .happy : .calm)
        return HStack(spacing: 14) {
            MascotView(color: .berry, mood: mood, animated: false)
                .frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 6) {
                Text(isToday ? "Today" : selectedDate.formatted(.dateTime.weekday(.wide).day().month()))
                    .font(.rounded(13, .semibold))
                    .foregroundColor(.cocoaSoft)
                Text(total == 0 ? "No habits yet" : "\(done) of \(total) done")
                    .font(.rounded(20, .heavy))
                    .foregroundColor(.cocoa)
                ProgressBar(value: total == 0 ? 0 : Double(done) / Double(total), color: .berry)
            }
        }
        .card()
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            MascotView(color: .lavender, mood: .sleepy)
                .frame(width: 110, height: 110)
            Text("Your pantry is empty")
                .font(.rounded(18, .bold))
                .foregroundColor(.cocoa)
            Text("Add a habit. Every time you complete it, Dot brings an ingredient to your bakery.")
                .font(.rounded(14))
                .foregroundColor(.cocoaSoft)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 20)
    }
}

struct HabitRow: View {
    @EnvironmentObject var store: GameStore
    let habit: Habit
    let date: Date
    @State private var bounce = false

    var body: some View {
        let done = habit.isDone(on: date)
        HStack(spacing: 14) {
            IconBadge(icon: habit.icon, color: habit.category.color, size: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(habit.title)
                    .font(.rounded(16, .bold))
                    .foregroundColor(.cocoa)
                    .strikethrough(done, color: .cocoaSoft)
                    .lineLimit(2)
                HStack(spacing: 10) {
                    Label("\(habit.currentStreak)", systemImage: "flame.fill")
                        .foregroundColor(habit.currentStreak > 0 ? .berry : .cocoaSoft)
                    Label(habit.category.ingredient.name, systemImage: habit.category.ingredient.symbol)
                        .foregroundColor(habit.category.ingredient.color)
                }
                .font(.rounded(12, .semibold))
            }
            Spacer(minLength: 0)
            Button {
                store.toggle(habit, on: date)
                withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) { bounce = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    withAnimation(.spring()) { bounce = false }
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(done ? habit.category.color : Color.clear)
                    Circle()
                        .stroke(habit.category.color, lineWidth: 3)
                    if done {
                        Image(systemName: "checkmark")
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundColor(.white)
                    }
                }
                .frame(width: 42, height: 42)
                .scaleEffect(bounce ? 1.25 : 1)
            }
            .buttonStyle(.plain)
        }
        .card(padding: 14)
    }
}
