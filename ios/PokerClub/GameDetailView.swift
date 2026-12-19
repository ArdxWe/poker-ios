import SwiftUI

struct GameDetailView: View {
    @EnvironmentObject private var store: ClubStore
    @Environment(\.dismiss) private var dismiss
    var gameId: String
    @State private var notice = ""
    @State private var confirmRemove = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let game = store.club?.games.first(where: { $0.id == gameId }) {
                    HandTable(game: game, photoFor: store.photoFor)
                    if !notice.isEmpty {
                        Text(notice).foregroundStyle(Theme.muted)
                    }
                    HStack(spacing: 10) {
                        SecondaryButton(label: "Share", height: 52, radius: 22) {
                            Task {
                                guard let url = await store.shareGame(game.id) else {
                                    notice = "Could not create a share link."
                                    return
                                }
                                SharePresenter.present(url)
                                notice = "Link copied."
                            }
                        }
                        SecondaryButton(label: "Remove", destructive: true, height: 52, radius: 22) { confirmRemove = true }
                    }
                } else {
                    Text("This game is not in the club.")
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clubScreen()
        .navigationTitle("Game")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Remove game", isPresented: $confirmRemove) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                Task {
                    if await store.deleteGame(gameId) == .ok {
                        dismiss()
                    } else {
                        notice = "Could not remove that game."
                    }
                }
            }
        } message: {
            let game = store.club?.games.first(where: { $0.id == gameId })
            let title = game.map { $0.title.isEmpty ? Ledger.formatPlayedAt($0.playedAt) : $0.title } ?? ""
            Text("Remove \(title)?")
        }
    }
}
