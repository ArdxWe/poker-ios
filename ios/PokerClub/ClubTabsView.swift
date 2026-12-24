import SwiftUI

enum ClubTab: Hashable {
    case club
    case players
    case newGame
}

private struct TabBarHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 58
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0 { value = next }
    }
}

struct ClubTabsView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var tab: ClubTab = .club
    @State private var newGameReset = 0
    @State private var tabBarHeight: CGFloat = 58

    var body: some View {
        ZStack {
            ZStack {
                tabPage(.club) { ClubHomeView() }
                tabPage(.players) { SavedPlayersView() }
                tabPage(.newGame) { NewGameView(resetToken: newGameReset) }
            }
            .safeAreaPadding(.bottom, tabBarHeight)

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                HStack(spacing: 0) {
                    tabButton(.club, "Club", icon: "suit.spade.fill", id: "tab-club")
                    tabButton(.players, "Players", icon: "person.2.fill", id: "tab-players")
                    tabButton(.newGame, "New game", icon: "plus.circle.fill", id: "tab-new-game")
                }
                .background(Theme.navy, ignoresSafeAreaEdges: .bottom)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: TabBarHeightKey.self, value: proxy.size.height)
                    }
                )
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isTabBar)
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .onPreferenceChange(TabBarHeightKey.self) { height in
            if abs(tabBarHeight - height) > 0.5 {
                tabBarHeight = height
            }
        }
        .onChange(of: tab) { _, _ in
            Task { await store.refresh() }
        }
    }

    private func tabPage<Content: View>(_ item: ClubTab, @ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
        }
        .opacity(tab == item ? 1 : 0)
        .allowsHitTesting(tab == item)
        .accessibilityHidden(tab != item)
        .zIndex(tab == item ? 1 : 0)
    }

    private func tabButton(_ item: ClubTab, _ title: LocalizedStringKey, icon: String, id: String) -> some View {
        let selected = tab == item
        return Button {
            if item == .newGame {
                newGameReset += 1
            }
            tab = item
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 21))
                    .frame(height: 24)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(selected ? Theme.sand : Theme.line)
            .frame(maxWidth: .infinity, minHeight: 58)
            .contentShape(Rectangle())
            .overlay(alignment: .top) {
                if selected {
                    Capsule().fill(Theme.sand).frame(width: 36, height: 3)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
