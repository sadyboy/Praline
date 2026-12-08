import SwiftUI
import Charts

// MARK: - Swirl gallery

struct SwirlGalleryView: View {
    @EnvironmentObject var store: GameStore
    @State private var selected: CaramelArt?

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            if store.data.arts.isEmpty {
                VStack(spacing: 14) {
                    MascotView(color: .caramel, mood: .calm)
                        .frame(width: 120, height: 120)
                    Text("No swirls yet")
                        .font(.rounded(18, .bold))
                        .foregroundColor(.cocoa)
                    Text("Finish a breathing session and your first caramel swirl will appear here.")
                        .font(.rounded(14))
                        .foregroundColor(.cocoaSoft)
                        .multilineTextAlignment(.center)
                }
                .padding(40)
            } else {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(store.data.arts) { art in
                        VStack(spacing: 8) {
                            CaramelPatternView(seed: art.seed, hue: art.hue, petals: art.petals, rings: art.rings)
                            Text(art.practice.name)
                                .font(.rounded(14, .bold))
                                .foregroundColor(.cocoa)
                            Text(art.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.rounded(11))
                                .foregroundColor(.cocoaSoft)
                        }
                        .card(padding: 12)
                        .onTapGesture { selected = art }
                    }
                }
                .padding(20)
            }
        }
        .screenBackground()
        .navigationTitle("Swirl Gallery")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selected) { art in
            SwirlDetailView(art: art)
        }
    }
}

struct SwirlDetailView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let art: CaramelArt
    @State private var rendered: UIImage?

    var body: some View {
        VStack(spacing: 18) {
            Capsule()
                .fill(Color.cocoa.opacity(0.2))
                .frame(width: 40, height: 5)
                .padding(.top, 10)
            Spacer()
            CaramelPatternView(seed: art.seed, hue: art.hue, petals: art.petals, rings: art.rings)
                .padding(.horizontal, 30)
                .shadow(color: Color(hue: art.hue, saturation: 0.6, brightness: 0.8).opacity(0.4), radius: 20, x: 0, y: 10)
            Text(art.practice.name)
                .font(.rounded(24, .heavy))
                .foregroundColor(.cocoa)
            Text("\(art.date.formatted(date: .long, time: .shortened))  ·  \(Int(art.seconds / 60)) min \(Int(art.seconds) % 60) s")
                .font(.rounded(14))
                .foregroundColor(.cocoaSoft)
            Spacer()
            if let rendered {
                let image = Image(uiImage: rendered)
                ShareLink(item: image, preview: SharePreview("My caramel swirl", image: image)) {
                    Label("Share swirl", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(CandyButtonStyle(color: .caramel))
                .padding(.horizontal, 24)
            }
            Button("Delete from gallery", role: .destructive) {
                store.deleteArt(art)
                dismiss()
            }
            .font(.rounded(15, .semibold))
            .padding(.bottom, 20)
        }
        .background(Color.cream.ignoresSafeArea())
        .onAppear { render() }
    }

    @MainActor
    private func render() {
        let content = CaramelPatternView(seed: art.seed, hue: art.hue, petals: art.petals, rings: art.rings)
            .frame(width: 1024, height: 1024)
            .background(Color.cream)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        rendered = renderer.uiImage
    }
}

// MARK: - Mood journal

struct MoodJournalView: View {
    @EnvironmentObject var store: GameStore
    @State private var mood: Int?
    @State private var note = ""

    private struct MoodPoint: Identifiable {
        let id = UUID()
        let date: Date
        let mood: Int
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "How are you right now?")
                    MoodPicker(selection: $mood)
                    TextField("What's on your mind? (optional)", text: $note, axis: .vertical)
                        .lineLimit(1...4)
                        .font(.rounded(15))
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.cream))
                    Button("Save entry") {
                        guard let mood else { return }
                        store.addMood(mood, note: note.trimmingCharacters(in: .whitespacesAndNewlines))
                        self.mood = nil
                        note = ""
                    }
                    .buttonStyle(CandyButtonStyle(color: mood == nil ? .cocoaSoft.opacity(0.5) : .sky))
                    .disabled(mood == nil)
                }
                .card()

                if points.count >= 2 {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Mood trend", subtitle: "Your last \(points.count) entries")
                        Chart(points) { p in
                            LineMark(x: .value("Date", p.date), y: .value("Mood", p.mood))
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(Color.sky)
                            PointMark(x: .value("Date", p.date), y: .value("Mood", p.mood))
                                .foregroundStyle(MoodScale.color(p.mood))
                        }
                        .chartYScale(domain: 1...5)
                        .chartYAxis {
                            AxisMarks(values: [1, 2, 3, 4, 5]) { value in
                                AxisGridLine()
                                AxisValueLabel {
                                    if let v = value.as(Int.self) {
                                        Text(MoodScale.label(v))
                                    }
                                }
                            }
                        }
                        .frame(height: 180)
                    }
                    .card()
                }

                if !store.data.moods.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "History")
                        ForEach(store.data.moods.prefix(40)) { entry in
                            HStack(alignment: .top, spacing: 12) {
                                MascotView(color: MoodScale.color(entry.mood),
                                           mood: MoodScale.mascotMood(entry.mood), animated: false)
                                    .frame(width: 40, height: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(MoodScale.label(entry.mood))
                                            .font(.rounded(15, .bold))
                                            .foregroundColor(.cocoa)
                                        Spacer()
                                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                            .font(.rounded(11))
                                            .foregroundColor(.cocoaSoft)
                                    }
                                    if !entry.note.isEmpty {
                                        Text(entry.note)
                                            .font(.rounded(14))
                                            .foregroundColor(.cocoaSoft)
                                    }
                                }
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Color.cream))
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.deleteMood(entry.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .card()
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Mood Journal")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var points: [MoodPoint] {
        store.data.moods.prefix(14).reversed().map { MoodPoint(date: $0.date, mood: $0.mood) }
    }
}
