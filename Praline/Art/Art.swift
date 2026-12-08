import SwiftUI

// All illustrations in the app are drawn in code — no third-party images.

// MARK: - Seeded random

struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &+ 0x9E37_79B9_7F4A_7C15
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

// MARK: - Sprinkles

struct SprinkleField: View {
    var seed: UInt64 = 1
    var count: Int = 40
    var colors: [Color] = [.berry, .mintGreen, .sky, .lemon, .lavender, .caramel]

    var body: some View {
        Canvas { context, size in
            var rng = SeededRNG(seed: seed)
            for _ in 0..<count {
                let x = Double.random(in: 0...Double(max(1, size.width)), using: &rng)
                let y = Double.random(in: 0...Double(max(1, size.height)), using: &rng)
                let angle = Double.random(in: 0...Double.pi, using: &rng)
                let color = colors[Int.random(in: 0..<colors.count, using: &rng)]
                var ctx = context
                ctx.translateBy(x: x, y: y)
                ctx.rotate(by: .radians(angle))
                let rect = CGRect(x: -6, y: -2, width: 12, height: 4)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(color))
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Mascot "Dot", an original gumdrop character

enum MascotMood {
    case happy, calm, wow, sleepy, sad
}

struct GumdropShape: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width
        let h = r.height
        var p = Path()
        let leftBase = CGPoint(x: r.minX + w * 0.06, y: r.maxY - h * 0.1)
        let rightBase = CGPoint(x: r.maxX - w * 0.06, y: r.maxY - h * 0.1)
        p.move(to: leftBase)
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX - w * 0.02, y: r.minY + h * 0.4),
                   control2: CGPoint(x: r.minX + w * 0.2, y: r.minY))
        p.addCurve(to: rightBase,
                   control1: CGPoint(x: r.maxX - w * 0.2, y: r.minY),
                   control2: CGPoint(x: r.maxX + w * 0.02, y: r.minY + h * 0.4))
        p.addQuadCurve(to: leftBase, control: CGPoint(x: r.midX, y: r.maxY + h * 0.08))
        p.closeSubpath()
        return p
    }
}

struct CurveLine: Shape {
    /// Positive bends down (smile), negative bends up (frown / closed eye).
    var bend: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.midY),
                       control: CGPoint(x: r.midX, y: r.midY + bend * r.height))
        return p
    }
}

struct MascotView: View {
    var color: Color = .berry
    var mood: MascotMood = .happy
    var animated: Bool = true
    @State private var bob = false

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Ellipse()
                    .fill(Color.cocoa.opacity(0.12))
                    .frame(width: s * 0.62, height: s * 0.09)
                    .offset(y: s * 0.43)
                    .scaleEffect(bob ? 0.92 : 1)

                character(size: s)
                    .frame(width: s * 0.88, height: s * 0.82)
                    .offset(y: bob ? -s * 0.035 : 0)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                bob = true
            }
        }
    }

    private func character(size s: CGFloat) -> some View {
        ZStack {
            GumdropShape()
                .fill(LinearGradient(colors: [color.opacity(0.75), color],
                                     startPoint: .top, endPoint: .bottom))
            SprinkleField(seed: 99, count: 14, colors: [.white.opacity(0.55)])
                .clipShape(GumdropShape())
            Ellipse()
                .fill(Color.white.opacity(0.45))
                .frame(width: s * 0.13, height: s * 0.24)
                .rotationEffect(.degrees(-28))
                .offset(x: -s * 0.22, y: -s * 0.1)
            face(size: s)
                .offset(y: s * 0.1)
        }
    }

    private func face(size s: CGFloat) -> some View {
        ZStack {
            HStack(spacing: s * 0.34) {
                Circle().fill(Color.white.opacity(0.35)).frame(width: s * 0.11)
                Circle().fill(Color.white.opacity(0.35)).frame(width: s * 0.11)
            }
            .offset(y: s * 0.06)

            VStack(spacing: s * 0.05) {
                HStack(spacing: s * 0.19) {
                    eye(size: s)
                    eye(size: s)
                }
                mouth(size: s)
            }
        }
    }

    @ViewBuilder
    private func eye(size s: CGFloat) -> some View {
        switch mood {
        case .calm, .sleepy:
            CurveLine(bend: mood == .calm ? -0.9 : 0.9)
                .stroke(Color.cocoa, style: StrokeStyle(lineWidth: s * 0.028, lineCap: .round))
                .frame(width: s * 0.1, height: s * 0.06)
        default:
            ZStack {
                Ellipse()
                    .fill(Color.cocoa)
                    .frame(width: s * 0.085, height: mood == .wow ? s * 0.12 : s * 0.1)
                Circle()
                    .fill(Color.white)
                    .frame(width: s * 0.03)
                    .offset(x: s * 0.014, y: -s * 0.022)
            }
        }
    }

    @ViewBuilder
    private func mouth(size s: CGFloat) -> some View {
        switch mood {
        case .happy:
            CurveLine(bend: 1.2)
                .stroke(Color.cocoa, style: StrokeStyle(lineWidth: s * 0.028, lineCap: .round))
                .frame(width: s * 0.16, height: s * 0.07)
        case .calm:
            CurveLine(bend: 0.8)
                .stroke(Color.cocoa, style: StrokeStyle(lineWidth: s * 0.026, lineCap: .round))
                .frame(width: s * 0.1, height: s * 0.05)
        case .wow:
            Ellipse()
                .fill(Color.cocoa)
                .frame(width: s * 0.07, height: s * 0.09)
        case .sleepy:
            Circle()
                .fill(Color.cocoa)
                .frame(width: s * 0.045)
        case .sad:
            CurveLine(bend: -1)
                .stroke(Color.cocoa, style: StrokeStyle(lineWidth: s * 0.026, lineCap: .round))
                .frame(width: s * 0.12, height: s * 0.06)
        }
    }
}

// MARK: - Bakery storefront

struct ScallopEdge: Shape {
    var count: Int

    func path(in r: CGRect) -> Path {
        var p = Path()
        let seg = r.width / CGFloat(max(1, count))
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        for i in (0..<count).reversed() {
            let x0 = r.minX + CGFloat(i) * seg
            p.addQuadCurve(to: CGPoint(x: x0, y: r.minY),
                           control: CGPoint(x: x0 + seg / 2, y: r.maxY * 2 - r.minY))
        }
        p.closeSubpath()
        return p
    }
}

struct StorefrontView: View {
    var name: String
    var level: Int
    var decor: Set<String>
    var awning: Color
    var bakedCount: Int

    @State private var steam = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack(alignment: .bottom) {
                // Sky
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xDDEEFF), Color(hex: 0xFFF1E0)],
                                         startPoint: .top, endPoint: .bottom))
                sun(w: w, h: h)

                // Ground
                Rectangle()
                    .fill(Color(hex: 0xBFE3A4))
                    .frame(height: h * 0.12)

                building(w: w, h: h)
                    .padding(.bottom, h * 0.1)

                if decor.contains("plants") {
                    HStack(spacing: 0) {
                        plant(size: h * 0.2)
                        plant(size: h * 0.16)
                        Spacer()
                    }
                    .padding(.horizontal, w * 0.05)
                    .padding(.bottom, h * 0.07)
                }

                if decor.contains("bench") {
                    bench(width: w * 0.15)
                        .offset(x: w * 0.4, y: -h * 0.08)
                }

                if decor.contains("balloons") {
                    balloons(size: h * 0.32)
                        .offset(x: w * 0.4, y: -h * 0.42)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { steam = true }
        }
    }

    private func sun(w: CGFloat, h: CGFloat) -> some View {
        Circle()
            .fill(Color.lemon.opacity(0.75))
            .frame(width: h * 0.18)
            .position(x: w * 0.12, y: h * 0.16)
    }

    private func building(w: CGFloat, h: CGFloat) -> some View {
        let bw = w * 0.66
        let floorH = h * 0.42
        let extraFloor = level >= 4

        return VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                if decor.contains("chimney") {
                    chimney(h: h)
                        .offset(x: bw * 0.3)
                }
                roof(width: bw, height: h * 0.14)
            }

            if extraFloor {
                ZStack {
                    Rectangle().fill(Color(hex: 0xFCE3E8))
                    HStack(spacing: bw * 0.12) {
                        roundWindow(size: floorH * 0.36)
                        roundWindow(size: floorH * 0.36)
                        if level >= 7 { roundWindow(size: floorH * 0.36) }
                    }
                }
                .frame(width: bw, height: floorH * 0.5)
            }

            ZStack(alignment: .top) {
                Rectangle().fill(Color(hex: 0xFFF3F0))
                awningView(width: bw * 1.08, height: floorH * 0.22)
                    .offset(y: -floorH * 0.02)

                signView(width: bw * 0.62, height: floorH * 0.16)
                    .offset(y: floorH * 0.24)

                HStack(alignment: .bottom, spacing: bw * 0.08) {
                    shopWindow(width: bw * 0.5, height: floorH * 0.36)
                    door(width: bw * 0.24, height: floorH * 0.5)
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(width: bw, height: floorH)
        }
        .overlay(alignment: .top) {
            if decor.contains("lights") {
                fairyLights(width: bw * 1.08)
                    .offset(y: (h * 0.14) + (extraFloor ? floorH * 0.5 : 0) - 4)
            }
        }
    }

    private func roof(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Trapezoid()
                .fill(Color.cocoa)
                .frame(width: width * 1.12, height: height)
            Trapezoid()
                .fill(Color(hex: 0x6B4434))
                .frame(width: width * 1.04, height: height * 0.55)
                .offset(y: height * 0.2)
        }
    }

    private func chimney(h: CGFloat) -> some View {
        VStack(spacing: 2) {
            ZStack {
                Circle().fill(Color.white.opacity(0.85)).frame(width: h * 0.07)
                    .offset(x: steam ? 6 : -4, y: steam ? -h * 0.1 : -h * 0.05)
                    .opacity(steam ? 0.2 : 0.9)
                Circle().fill(Color.white.opacity(0.85)).frame(width: h * 0.05)
                    .offset(x: steam ? -5 : 3, y: steam ? -h * 0.05 : -h * 0.01)
            }
            Rectangle()
                .fill(Color(hex: 0xA0523D))
                .frame(width: h * 0.08, height: h * 0.13)
        }
    }

    private func awningView(width: CGFloat, height: CGFloat) -> some View {
        let stripes = 9
        return ZStack(alignment: .top) {
            HStack(spacing: 0) {
                ForEach(0..<stripes, id: \.self) { i in
                    Rectangle().fill(i % 2 == 0 ? awning : Color.white)
                }
            }
            .frame(height: height * 0.7)
            HStack(spacing: 0) {
                ForEach(0..<stripes, id: \.self) { i in
                    ScallopEdge(count: 1)
                        .fill(i % 2 == 0 ? awning : Color.white)
                }
            }
            .frame(height: height * 0.25)
            .offset(y: height * 0.7)
        }
        .frame(width: width, height: height, alignment: .top)
        .shadow(color: Color.cocoa.opacity(0.15), radius: 2, x: 0, y: 2)
    }

    private func fairyLights(width: CGFloat) -> some View {
        let colors: [Color] = [.lemon, .berry, .mintGreen, .sky, .lavender]
        return HStack(spacing: 0) {
            ForEach(0..<12, id: \.self) { i in
                Circle()
                    .fill(colors[i % colors.count])
                    .frame(width: 7, height: 7)
                    .shadow(color: colors[i % colors.count], radius: steam ? 4 : 1)
                    .offset(y: CGFloat(sin(Double(i) / 11.0 * Double.pi)) * 6)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(width: width)
    }

    private func signView(width: CGFloat, height: CGFloat) -> some View {
        let gold = decor.contains("goldsign")
        return Text(name)
            .font(.rounded(min(16, height * 0.6), .heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .foregroundColor(gold ? Color.cocoa : .white)
            .padding(.horizontal, 10)
            .frame(width: width, height: height)
            .background(
                Capsule().fill(gold
                               ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xFFE08A), Color(hex: 0xE0A93F)],
                                                              startPoint: .top, endPoint: .bottom))
                               : AnyShapeStyle(Color.cocoa))
            )
    }

    private func shopWindow(width: CGFloat, height: CGFloat) -> some View {
        let shown = min(5, max(1, bakedCount))
        let colors: [Color] = [.berry, .caramel, .lemon, .lavender, .mintGreen]
        return VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(hex: 0xCFE8F7))
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.cocoa, lineWidth: 3)
                HStack(spacing: 3) {
                    ForEach(0..<shown, id: \.self) { i in
                        VStack(spacing: 0) {
                            Circle()
                                .fill(bakedCount == 0 ? Color.white.opacity(0.6) : colors[i % colors.count])
                                .frame(width: width * 0.13, height: width * 0.13)
                            Rectangle()
                                .fill(Color(hex: 0xE3B77F))
                                .frame(width: width * 0.13, height: width * 0.06)
                        }
                    }
                }
                .padding(.bottom, 5)
                Rectangle()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 6, height: height)
                    .rotationEffect(.degrees(20))
                    .offset(x: -width * 0.25)
                    .clipped()
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            if decor.contains("flowerbox") {
                flowerBox(width: width * 1.06)
            }
        }
    }

    private func flowerBox(width: CGFloat) -> some View {
        let colors: [Color] = [.berry, .lemon, .lavender, .berry, .sky]
        return ZStack(alignment: .bottom) {
            HStack(spacing: 2) {
                ForEach(0..<5, id: \.self) { i in
                    Circle().fill(colors[i]).frame(width: 8, height: 8)
                }
            }
            .offset(y: -8)
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: 0x8B5A3C))
                .frame(width: width, height: 9)
        }
    }

    private func door(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            UnevenTopRect()
                .fill(awning.opacity(0.85))
            UnevenTopRect()
                .stroke(Color.cocoa, lineWidth: 3)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.white.opacity(0.6))
                .frame(width: width * 0.5, height: height * 0.3)
                .offset(y: -height * 0.15)
            Circle()
                .fill(Color.lemon)
                .frame(width: 6, height: 6)
                .offset(x: width * 0.28, y: height * 0.08)
        }
        .frame(width: width, height: height)
    }

    private func roundWindow(size: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color(hex: 0xCFE8F7))
            Circle().stroke(Color.cocoa, lineWidth: 3)
            Rectangle().fill(Color.cocoa).frame(width: 2, height: size)
            Rectangle().fill(Color.cocoa).frame(width: size, height: 2)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private func plant(size: CGFloat) -> some View {
        VStack(spacing: -size * 0.1) {
            ZStack {
                Circle().fill(Color.leaf).frame(width: size * 0.55).offset(x: -size * 0.12)
                Circle().fill(Color(hex: 0x5FA243)).frame(width: size * 0.5).offset(x: size * 0.12, y: -size * 0.08)
                Circle().fill(Color.leaf.opacity(0.9)).frame(width: size * 0.4).offset(y: -size * 0.22)
            }
            Trapezoid(inset: 0.18, flipped: true)
                .fill(Color(hex: 0xD9774B))
                .frame(width: size * 0.45, height: size * 0.35)
        }
    }

    private func bench(width: CGFloat) -> some View {
        VStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 2).fill(Color(hex: 0x8B5A3C)).frame(width: width, height: 5)
            RoundedRectangle(cornerRadius: 2).fill(Color(hex: 0x8B5A3C)).frame(width: width, height: 5)
            HStack {
                Rectangle().fill(Color.cocoa).frame(width: 3, height: 10)
                Spacer()
                Rectangle().fill(Color.cocoa).frame(width: 3, height: 10)
            }
            .frame(width: width * 0.85)
        }
    }

    private func balloons(size: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            Path { p in
                p.move(to: CGPoint(x: size * 0.5, y: size))
                p.addLine(to: CGPoint(x: size * 0.3, y: size * 0.35))
                p.move(to: CGPoint(x: size * 0.5, y: size))
                p.addLine(to: CGPoint(x: size * 0.68, y: size * 0.3))
            }
            .stroke(Color.cocoa.opacity(0.5), lineWidth: 1)
            Ellipse().fill(Color.berry).frame(width: size * 0.3, height: size * 0.37)
                .position(x: size * 0.3, y: size * 0.2)
            Ellipse().fill(Color.sky).frame(width: size * 0.3, height: size * 0.37)
                .position(x: size * 0.68, y: size * 0.16)
                .offset(y: steam ? -3 : 3)
        }
        .frame(width: size, height: size)
    }
}

struct Trapezoid: Shape {
    var inset: CGFloat = 0.08
    var flipped: Bool = false

    func path(in r: CGRect) -> Path {
        var p = Path()
        let i = r.width * inset
        if flipped {
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - i, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + i, y: r.maxY))
        } else {
            p.move(to: CGPoint(x: r.minX + i, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - i, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        }
        p.closeSubpath()
        return p
    }
}

struct UnevenTopRect: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let radius = r.width / 2
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + radius))
        p.addArc(center: CGPoint(x: r.midX, y: r.minY + radius), radius: radius,
                 startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Pantry jar

struct JarView: View {
    var fill: Double
    var color: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let bodyH = h * 0.86
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.cocoa.opacity(0.85))
                    .frame(width: w * 0.72, height: h * 0.12)
                    .padding(.bottom, h * 0.02)
                ZStack(alignment: .bottom) {
                    Rectangle().fill(Color.white.opacity(0.7))
                    Rectangle()
                        .fill(LinearGradient(colors: [color.opacity(0.75), color],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(height: bodyH * CGFloat(min(1, max(0.04, fill))))
                    Capsule()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: w * 0.08, height: bodyH * 0.45)
                        .offset(x: -w * 0.28, y: -bodyH * 0.3)
                }
                .frame(width: w, height: bodyH)
                .clipShape(RoundedRectangle(cornerRadius: w * 0.26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: w * 0.26, style: .continuous)
                        .stroke(Color.cocoa.opacity(0.15), lineWidth: 2)
                )
            }
        }
    }
}

// MARK: - Pastries (recipe art)

struct DripShape: Shape {
    var drips: Int = 6

    func path(in r: CGRect) -> Path {
        var p = Path()
        let base = r.minY + r.height * 0.4
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: base))
        let seg = r.width / CGFloat(max(1, drips))
        for i in (0..<drips).reversed() {
            let x0 = r.minX + CGFloat(i) * seg
            let depth: CGFloat = i % 2 == 0 ? r.height * 1.2 : r.height * 0.75
            p.addQuadCurve(to: CGPoint(x: x0, y: base),
                           control: CGPoint(x: x0 + seg / 2, y: r.minY + depth))
        }
        p.closeSubpath()
        return p
    }
}

struct PastryArt: View {
    let recipe: Recipe
    var locked: Bool = false

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Circle()
                    .fill(Color(hex: recipe.tint).opacity(0.18))
                pastry(size: s)
                    .frame(width: s * 0.8, height: s * 0.8)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .saturation(locked ? 0 : 1)
            .opacity(locked ? 0.45 : 1)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var tint: Color { Color(hex: recipe.tint) }
    private var accent: Color { Color(hex: recipe.accent) }

    @ViewBuilder
    private func pastry(size s: CGFloat) -> some View {
        switch recipe.style {
        case .bun:
            ZStack {
                Ellipse().fill(Color(hex: 0xC98A4B)).frame(width: s * 0.7, height: s * 0.3).offset(y: s * 0.12)
                Ellipse().fill(tint).frame(width: s * 0.66, height: s * 0.5).offset(y: -s * 0.02)
                SprinkleField(seed: 5, count: 10, colors: [accent])
                    .frame(width: s * 0.5, height: s * 0.25)
                    .offset(y: -s * 0.08)
            }
        case .muffin:
            ZStack {
                Trapezoid(inset: 0.14, flipped: true)
                    .fill(Color(hex: 0xF7E6D0))
                    .frame(width: s * 0.5, height: s * 0.3)
                    .offset(y: s * 0.17)
                Circle().fill(tint).frame(width: s * 0.6).offset(y: -s * 0.08)
                    .mask(Rectangle().frame(width: s * 0.6, height: s * 0.42).offset(y: -s * 0.1))
                Circle().fill(accent).frame(width: s * 0.1).offset(y: -s * 0.33)
            }
        case .cookie:
            ZStack {
                Circle().fill(tint).frame(width: s * 0.72)
                Circle().stroke(Color.cocoa.opacity(0.15), lineWidth: s * 0.03).frame(width: s * 0.66)
                ForEach(0..<6, id: \.self) { i in
                    let a = Double(i) / 6 * 2 * Double.pi + 0.4
                    let rr = s * (i % 2 == 0 ? 0.2 : 0.12)
                    Circle().fill(accent)
                        .frame(width: s * 0.09)
                        .offset(x: CGFloat(cos(a)) * rr, y: CGFloat(sin(a)) * rr)
                }
            }
        case .tart:
            ZStack {
                Ellipse().fill(tint).frame(width: s * 0.82, height: s * 0.42).offset(y: s * 0.06)
                Ellipse().fill(Color(hex: 0xFFF1C9)).frame(width: s * 0.66, height: s * 0.28).offset(y: s * 0.02)
                ForEach(0..<7, id: \.self) { i in
                    let a = Double(i) / 7 * 2 * Double.pi
                    Circle().fill(accent)
                        .frame(width: s * 0.1)
                        .offset(x: CGFloat(cos(a)) * s * 0.2, y: CGFloat(sin(a)) * s * 0.07 + s * 0.02)
                }
            }
        case .cake:
            ZStack {
                RoundedRectangle(cornerRadius: s * 0.05).fill(tint)
                    .frame(width: s * 0.66, height: s * 0.44)
                    .offset(y: s * 0.1)
                Rectangle().fill(accent.opacity(0.9))
                    .frame(width: s * 0.66, height: s * 0.05)
                    .offset(y: s * 0.12)
                DripShape(drips: 5).fill(accent)
                    .frame(width: s * 0.66, height: s * 0.12)
                    .offset(y: -s * 0.08)
                Circle().fill(Color.berry).frame(width: s * 0.12).offset(y: -s * 0.2)
            }
        case .roll:
            ZStack {
                Circle().fill(tint).frame(width: s * 0.7)
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(accent, lineWidth: s * 0.035)
                        .frame(width: s * (0.18 + CGFloat(i) * 0.16))
                        .offset(x: CGFloat(i) * s * 0.02)
                }
            }
        }
    }
}

// MARK: - Layered cake (brain profile)

struct CakeLayer: Identifiable {
    let id: String
    let color: Color
    let value: Double
}

struct LayeredCakeView: View {
    var layers: [CakeLayer]
    @State private var flicker = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let maxLayerH = geo.size.height * 0.17
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                candle(size: geo.size.height * 0.16)
                ForEach(Array(layers.enumerated().reversed()), id: \.element.id) { index, layer in
                    let width = w * (0.9 - CGFloat(index) * 0.12)
                    let height = maxLayerH * 0.35 + maxLayerH * 0.65 * CGFloat(layer.value)
                    ZStack(alignment: .top) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(LinearGradient(colors: [layer.color.opacity(0.8), layer.color],
                                                 startPoint: .top, endPoint: .bottom))
                        DripShape(drips: 7)
                            .fill(Color.white.opacity(0.9))
                            .frame(height: min(16, height * 0.4))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .frame(width: width, height: height)
                }
                Capsule()
                    .fill(Color.cocoa.opacity(0.15))
                    .frame(width: w, height: 12)
            }
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { flicker = true }
        }
    }

    private func candle(size: CGFloat) -> some View {
        VStack(spacing: 0) {
            Ellipse()
                .fill(LinearGradient(colors: [.lemon, .caramel], startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.18, height: size * (flicker ? 0.3 : 0.26))
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [.white, Color(hex: 0xF4A9BF)], startPoint: .leading, endPoint: .trailing))
                .frame(width: size * 0.12, height: size * 0.6)
        }
    }
}

// MARK: - Islands

struct BlobShape: Shape {
    var seed: UInt64
    var points: Int = 9

    func path(in r: CGRect) -> Path {
        var rng = SeededRNG(seed: seed)
        let n = max(5, points)
        let center = CGPoint(x: r.midX, y: r.midY)
        var pts: [CGPoint] = []
        for i in 0..<n {
            let radius = Double.random(in: 0.78...1.0, using: &rng)
            let a = Double(i) / Double(n) * 2 * Double.pi
            pts.append(CGPoint(x: center.x + CGFloat(cos(a) * radius) * r.width / 2,
                               y: center.y + CGFloat(sin(a) * radius) * r.height / 2))
        }
        func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }
        var p = Path()
        p.move(to: mid(pts[n - 1], pts[0]))
        for i in 0..<n {
            p.addQuadCurve(to: mid(pts[i], pts[(i + 1) % n]), control: pts[i])
        }
        p.closeSubpath()
        return p
    }
}

struct IslandArt: View {
    let skill: BrainSkill
    var locked: Bool = false

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                BlobShape(seed: skill.seed + 3)
                    .fill(Color.sky.opacity(0.22))
                    .frame(width: s, height: s * 0.82)
                BlobShape(seed: skill.seed)
                    .fill(Color(hex: 0xF5DFB5))
                    .frame(width: s * 0.82, height: s * 0.66)
                BlobShape(seed: skill.seed + 1)
                    .fill(LinearGradient(colors: [skill.color.opacity(0.7), skill.color],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: s * 0.66, height: s * 0.5)
                topping(size: s)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .saturation(locked ? 0.1 : 1)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private func topping(size s: CGFloat) -> some View {
        switch skill {
        case .logic:
            HStack(alignment: .bottom, spacing: -s * 0.05) {
                peak(width: s * 0.2, height: s * 0.2)
                peak(width: s * 0.26, height: s * 0.3)
                peak(width: s * 0.18, height: s * 0.16)
            }
            .offset(y: -s * 0.05)
        case .memory:
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.white)
                        .frame(width: s * (0.16 + CGFloat(i) * 0.04))
                        .offset(x: CGFloat(i - 1) * s * 0.11, y: CGFloat(i % 2) * -s * 0.04)
                }
                Image(systemName: "sparkle")
                    .font(.system(size: s * 0.08, weight: .bold))
                    .foregroundColor(.white)
                    .offset(x: s * 0.2, y: -s * 0.14)
            }
        case .focus:
            HStack(spacing: s * 0.02) {
                ForEach(0..<3, id: \.self) { i in
                    UnevenTopRect()
                        .fill([Color.berry, Color.lemon, Color.lavender][i])
                        .frame(width: s * 0.1, height: s * (0.13 + CGFloat(i % 2) * 0.05))
                }
            }
        case .numbers:
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    RoundedRectangle(cornerRadius: s * 0.02)
                        .fill(Color(hex: 0xA0623A))
                        .frame(width: s * 0.14, height: s * 0.09)
                        .overlay(
                            RoundedRectangle(cornerRadius: s * 0.02)
                                .stroke(Color.white.opacity(0.5), lineWidth: 1.5)
                        )
                        .rotationEffect(.degrees(Double(i * 18 - 18)))
                        .offset(x: CGFloat(i - 1) * s * 0.12, y: CGFloat(i % 2) * s * 0.04)
                }
            }
        }
    }

    private func peak(width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Triangle().fill(Color(hex: 0xEADBC8))
            Triangle().fill(Color.white)
                .frame(width: width * 0.4, height: height * 0.4)
        }
        .frame(width: width, height: height)
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Caramel swirl (breathing art)

struct CaramelPatternView: View {
    var seed: UInt64
    var hue: Double
    var petals: Int
    var rings: Int
    var progress: Double = 1
    var spin: Double = 0

    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = Double(min(size.width, size.height)) / 2 * 0.96
            let disc = CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)
            let light = Color(hue: hue, saturation: 0.28, brightness: 1.0)
            let deep = Color(hue: hue, saturation: 0.7, brightness: 0.72)

            ctx.fill(Path(ellipseIn: disc),
                     with: .radialGradient(Gradient(colors: [light, deep]),
                                           center: c, startRadius: 0, endRadius: radius))

            var rng = SeededRNG(seed: seed)
            let total = max(1, rings)
            let shown = Double(total) * min(1, max(0, progress))

            for ring in 0..<total {
                let k = Double(petals + Int.random(in: 0...3, using: &rng))
                let phase = Double.random(in: 0...(2 * Double.pi), using: &rng)
                let wobble = Double.random(in: 0.35...0.55, using: &rng)
                let local = min(1, max(0, shown - Double(ring)))
                if local <= 0 { continue }

                let scale = radius * (0.92 - Double(ring) * 0.5 / Double(total))
                let ringHue = (hue + Double(ring) * 0.035).truncatingRemainder(dividingBy: 1)
                let steps = 300
                let maxT = 2 * Double.pi * local
                var path = Path()
                for s in 0...steps {
                    let t = maxT * Double(s) / Double(steps)
                    let r = scale * ((1 - wobble) + wobble * cos(k * t + phase))
                    let a = t + spin * (ring % 2 == 0 ? 1 : -1)
                    let pt = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
                    if s == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                }
                let stroke = Color(hue: ringHue, saturation: 0.6, brightness: 1.0).opacity(0.85)
                ctx.stroke(path, with: .color(stroke),
                           style: StrokeStyle(lineWidth: 2.4 + Double(ring % 3), lineCap: .round, lineJoin: .round))
                ctx.stroke(path, with: .color(.white.opacity(0.3)), lineWidth: 0.8)
            }

            let gloss = CGRect(x: c.x - radius * 0.55, y: c.y - radius * 0.8, width: radius * 0.7, height: radius * 0.32)
            ctx.fill(Path(ellipseIn: gloss), with: .color(.white.opacity(0.16)))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
