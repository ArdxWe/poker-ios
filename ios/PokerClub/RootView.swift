import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: ClubStore

    var body: some View {
        NavigationStack {
            Group {
                if store.shareRoute != nil {
                    SharedView()
                } else if store.status == .booting {
                    boot
                } else if store.issuedPassword != nil {
                    PasswordView()
                } else if store.status == .ready {
                    ClubHomeView()
                } else {
                    DoorView()
                }
            }
            .background(Theme.paper.ignoresSafeArea())
        }
        .tint(Theme.felt)
    }

    private var boot: some View {
        VStack(spacing: 8) {
            Text("Poker Club")
                .font(.system(size: 28, weight: .bold))
            Text("Opening club…")
                .opacity(0.8)
        }
        .foregroundStyle(Theme.paper)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.feltDeep.ignoresSafeArea())
    }
}
