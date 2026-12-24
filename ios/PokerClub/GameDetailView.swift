import SwiftUI

struct GameDetailView: View {
    @EnvironmentObject private var store: ClubStore
    @Environment(\.dismiss) private var dismiss
    var gameId: String
    @State private var notice = ""
    @State private var removeError = ""
    @State private var confirmRemove = false

    private var game: Game? {
        store.club?.games.first { $0.id == gameId }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let game {
                    HandTable(game: game, photoFor: store.photoFor)
                    if !removeError.isEmpty {
                        Text(removeError)
                            .foregroundStyle(Theme.danger)
                    }
                    SecondaryButton(label: "Remove", destructive: true, height: 52, radius: 22) { confirmRemove = true }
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
        .toolbar {
            if let game {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareButton(label: "Share game", notice: $notice, stillValid: {
                        store.club?.games.contains(where: { $0.id == gameId }) == true
                    }) {
                        await store.shareGame(game.id)
                    }
                    .accessibilityIdentifier("share-game")
                }
            }
        }
        .alert(notice, isPresented: Binding(
            get: { !notice.isEmpty },
            set: { if !$0 { notice = "" } }
        )) {
            Button("OK", role: .cancel) { notice = "" }
        }
        .alert("Remove game", isPresented: $confirmRemove) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                Task {
                    store.holdRemoval()
                    defer { store.releaseRemoval() }
                    removeError = ""
                    if await store.deleteGame(gameId) == .ok {
                        dismiss()
                    } else {
                        removeError = "Could not remove that game."
                    }
                }
            }
        } message: {
            let title = game.map { $0.title.isEmpty ? Ledger.formatPlayedAt($0.playedAt) : $0.title } ?? ""
            Text("Remove \(title)?")
        }
    }
}
