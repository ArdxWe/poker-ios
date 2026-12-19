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
            .background(Theme.backdrop.ignoresSafeArea())
        }
        .tint(Theme.sand)
        .preferredColorScheme(.dark)
    }

    private var boot: some View {
        VStack(spacing: 8) {
            ClubCrest(size: 72)
            Text("HomePoker")
                .font(Theme.display(36))
                .lineLimit(1)
                .minimumScaleFactor(0.35)
            Text("Opening club…")
                .opacity(0.8)
        }
        .foregroundStyle(Theme.ivory)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.backdrop.ignoresSafeArea())
    }
}
