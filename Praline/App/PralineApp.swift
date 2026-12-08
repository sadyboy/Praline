import SwiftUI

@main
struct PralineApp: App {
    @StateObject private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        ZStack(alignment: .top) {
            if store.data.onboarded {
                MainTabView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }

            if let toast = store.toast {
                ToastView(toast: toast)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
                    .onTapGesture { store.toast = nil }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: store.data.onboarded)
    }
}

struct MainTabView: View {
    @EnvironmentObject var store: GameStore

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Color.cream)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance

        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.largeTitleTextAttributes = [
            .foregroundColor: UIColor(Color.cocoa),
            .font: UIFont.rounded(size: 32, weight: .heavy)
        ]
        nav.titleTextAttributes = [
            .foregroundColor: UIColor(Color.cocoa),
            .font: UIFont.rounded(size: 17, weight: .bold)
        ]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
    }

    var body: some View {
        TabView(selection: $store.tab) {
            BakeryHomeView()
                .tabItem { Label("Bakery", systemImage: "house.fill") }
                .tag(AppTab.bakery)
            HabitsView()
                .tabItem { Label("Habits", systemImage: "checklist") }
                .tag(AppTab.habits)
            BrainMapView()
                .tabItem { Label("Islands", systemImage: "map.fill") }
                .tag(AppTab.brain)
            BreatheHomeView()
                .tabItem { Label("Breathe", systemImage: "wind") }
                .tag(AppTab.breathe)
            ProfileView()
                .tabItem { Label("Me", systemImage: "person.crop.circle.fill") }
                .tag(AppTab.profile)
        }
        .tint(.berry)
    }
}

extension UIFont {
    static func rounded(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }
}

struct ToastView: View {
    let toast: Toast

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(icon: toast.icon, color: toast.color, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.rounded(16, .bold))
                    .foregroundColor(.cocoa)
                Text(toast.subtitle)
                    .font(.rounded(13))
                    .foregroundColor(.cocoaSoft)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.cocoa.opacity(0.18), radius: 14, x: 0, y: 6)
        )
    }
}
