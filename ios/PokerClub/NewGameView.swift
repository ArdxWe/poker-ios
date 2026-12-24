import PhotosUI
import SwiftUI
import UIKit

struct NewGameView: View {
    @EnvironmentObject private var store: ClubStore
    @Environment(\.dismiss) private var dismiss
    var resetToken = 0
    @State private var session = Session(oneBuyIn: 200, players: [])
    @State private var buyInText = "200"
    @State private var gameName = ""
    @State private var naming = false
    @State private var saving = false
    @State private var error = ""
    @State private var photoError = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var pickingPhoto = false
    @State private var photoPlayerId: String?
    @State private var savedGameId: String?
    @State private var confirmClear = false
    @FocusState private var focusedPlayer: String?

    private var buyIn: Int? { Ledger.chipsLeft(buyInText) }
    private var hasBuyIn: Bool { (buyIn ?? 0) >= 1 }
    private var oneBuyIn: Int { hasBuyIn ? (buyIn ?? session.oneBuyIn) : session.oneBuyIn }
    private var summary: Summary { Ledger.summarize(Session(oneBuyIn: oneBuyIn, players: session.players)) }
    private var seated: Set<String> {
        Set(session.players.map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
    }
    private var roster: [String] { Ledger.savedPlayers(store.club?.games ?? []).map(\.name) }
    private var available: [String] { roster.filter { !seated.contains($0.lowercased()) } }
    private var missingNames: Bool { session.players.contains { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } }
    private var duplicateNames: Bool { Ledger.hasDuplicateNames(session.players) }
    private var shortBuyIns: Bool { session.players.contains { $0.buyIns < 1 } }
    private var missingStacks: [String] {
        session.players.enumerated().compactMap { index, player in
            player.left == nil ? (player.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "player \(index + 1)" : player.name.trimmingCharacters(in: .whitespacesAndNewlines)) : nil
        }
    }
    private var ready: Bool { hasBuyIn && !missingNames && !duplicateNames && !shortBuyIns && missingStacks.isEmpty && !session.players.isEmpty }
    private var balanceMessage: String {
        guard ready, summary.offBy != 0 else { return "" }
        return "\(Ledger.formatAmount(abs(summary.offBy))) \(summary.offBy > 0 ? "more" : "fewer") chips left than bought in."
    }

    var body: some View {
        form
            .navigationDestination(item: $savedGameId) { gameId in
                GameDetailView(gameId: gameId)
            }
            .onChange(of: resetToken) { _, _ in
                savedGameId = nil
            }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                setupCard
                if !session.players.isEmpty {
                    playerList
                }
                newPlayerButton
                if !available.isEmpty {
                    savedPlayers
                }
                if !hasBuyIn { alert("Enter a buy-in amount greater than 0.") }
                if missingNames { alert("Enter a name for each player.") }
                if duplicateNames { alert("Each player can only be added once.") }
                if shortBuyIns { alert("Each player needs at least 1 buy-in.") }
                if !missingStacks.isEmpty {
                    alert("Enter chips left for \(missingStacks.joined(separator: ", ")). Enter 0 for anyone who ran out of chips.")
                }
                if !balanceMessage.isEmpty { alert(balanceMessage) }
                if !photoError.isEmpty { alert(photoError) }
                if !error.isEmpty { alert(error) }
                if naming { namingCard } else { actions }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clubScreen()
        .navigationTitle("New game")
        .navigationBarTitleDisplayMode(.inline)
        .photosPicker(isPresented: $pickingPhoto, selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item, let photoPlayerId else { return }
            Task { await applyPhoto(item, playerId: photoPlayerId) }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    focusedPlayer = nil
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
        .alert("Clear this game?", isPresented: $confirmClear) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) {
                session.players = []
                focusedPlayer = nil
                naming = false
            }
        } message: {
            Text("This removes every player row.")
        }
    }

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("One buy-in").fontWeight(.semibold).foregroundStyle(Theme.ink)
            TextField("200", text: $buyInText)
                .keyboardType(.numberPad)
                .textFieldStyle(ClubFieldStyle())
                .accessibilityIdentifier("buy-in")
                .onChange(of: buyInText) { _, text in
                    let digits = text.filter(\.isNumber)
                    if digits != text { buyInText = digits }
                    if let parsed = Ledger.chipsLeft(digits), parsed >= 1 {
                        session.oneBuyIn = parsed
                    }
                }
        }
        .modifier(CardBackground())
    }

    private var newPlayerButton: some View {
        SecondaryButton(label: "New player", height: 52, radius: 22) {
            addRow()
        }
        .accessibilityIdentifier("new-player")
    }

    private var savedPlayers: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(session.players.isEmpty ? "Choose players" : "Add players")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.ink)
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(spacing: 8) {
                    ForEach(available, id: \.self) { name in
                        Button {
                            seat(name, avatar: store.photoFor(name))
                        } label: {
                            HStack(spacing: 8) {
                                PlayerFace(name: name, src: store.photoFor(name), size: 28)
                                Text(name).fontWeight(.semibold).foregroundStyle(Theme.ink)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(Theme.field)
                            .clipShape(Capsule())
                        }
                        .accessibilityLabel("Add \(name)")
                    }
                }
            }
        }
    }

    private var playerList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Player")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .padding(.bottom, 6)
            ForEach(session.players) { player in
                playerRow(player)
            }
        }
        .modifier(CardBackground())
    }

    private func playerRow(_ player: Player) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    photoPlayerId = player.id
                    pickingPhoto = true
                } label: {
                    PlayerFace(name: player.name.isEmpty ? "Player" : player.name, src: player.avatar ?? store.photoFor(player.name), size: 32)
                }
                .accessibilityLabel("Photo for \(player.name.isEmpty ? "player" : player.name)")
                TextField("Name", text: nameBinding(player.id))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .focused($focusedPlayer, equals: player.id)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("player-name")
                Button {
                    session.players.removeAll { $0.id == player.id }
                } label: {
                    Text("×")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Theme.danger)
                        .frame(width: 36, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Remove \(player.name)")
            }
            HStack(spacing: 8) {
                Color.clear.frame(width: 32, height: 1)
                HStack(spacing: 0) {
                    Button("−") {
                        guard player.buyIns > 1 else { return }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        update(player.id) { $0.buyIns -= 1 }
                    }
                    .frame(width: 36, height: 44)
                    .contentShape(Rectangle())
                    .disabled(player.buyIns <= 1)
                    .opacity(player.buyIns <= 1 ? 0.42 : 1)
                    .accessibilityLabel("Remove a buy-in for \(player.name)")
                    Text("\(player.buyIns)")
                        .fontWeight(.bold)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity)
                    Button("+") {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        update(player.id) { $0.buyIns += 1 }
                    }
                    .frame(width: 36, height: 44)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Add a buy-in for \(player.name)")
                }
                .foregroundStyle(Theme.sand)
                .frame(width: 108, height: 44)
                .background(Theme.field)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                Text("Left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                TextField("0", text: leftBinding(player))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 17, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Theme.ink)
                    .frame(width: 72, height: 44)
                    .background(Theme.field)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("Chips left for \(player.name)")
                Spacer(minLength: 0)
            }
        }
        .padding(.vertical, 8)
        .overlay(alignment: .top) { Divider().overlay(Theme.line.opacity(0.32)) }
    }

    private var namingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                Text("Game name").fontWeight(.semibold).foregroundStyle(Theme.ink)
                Text("optional").foregroundStyle(Theme.muted)
            }
            TextField("", text: $gameName)
                .textFieldStyle(ClubFieldStyle())
                .accessibilityIdentifier("game-name")
            HStack(spacing: 10) {
                SecondaryButton(label: "Cancel", height: 52, radius: 22) { naming = false }
                    .frame(width: 108)
                PrimaryButton(label: saving ? "Saving…" : (balanceMessage.isEmpty ? "Save" : "Save anyway"), disabled: !ready || saving) {
                    Task { await save() }
                }
                .accessibilityIdentifier("save-game")
            }
        }
        .modifier(CardBackground())
    }

    private var actions: some View {
        HStack(spacing: 10) {
            SecondaryButton(label: "Clear", disabled: session.players.isEmpty, height: 52, radius: 22) {
                confirmClear = true
            }
            .frame(width: 108)
            PrimaryButton(label: "Record", disabled: !ready) { naming = true }
                .accessibilityIdentifier("record-game")
        }
    }

    private func alert(_ text: String) -> some View {
        Text(text).foregroundStyle(Theme.danger)
    }

    private func addRow() {
        let player = Player(id: Ledger.newId(), name: "", buyIns: 1, left: nil)
        session.players.append(player)
        naming = false
        focusedPlayer = player.id
    }

    private func seat(_ name: String, avatar: String?) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !seated.contains(trimmed.lowercased()) else { return }
        var player = Player(id: Ledger.newId(), name: trimmed, buyIns: 1, left: nil)
        if let avatar, !avatar.isEmpty { player.avatar = avatar }
        session.players.append(player)
        naming = false
        focusedPlayer = nil
        if let avatar, !avatar.isEmpty {
            let seen = store.sessionGeneration
            Task { _ = await store.saveAvatar(name: trimmed, image: avatar, seen: seen) }
        }
    }

    private func update(_ id: String, _ patch: (inout Player) -> Void) {
        guard let index = session.players.firstIndex(where: { $0.id == id }) else { return }
        patch(&session.players[index])
    }

    private func nameBinding(_ id: String) -> Binding<String> {
        Binding(
            get: { session.players.first(where: { $0.id == id })?.name ?? "" },
            set: { value in update(id) { $0.name = value } }
        )
    }

    private func leftBinding(_ player: Player) -> Binding<String> {
        Binding(
            get: { player.left.map(String.init) ?? "" },
            set: { text in
                if text.isEmpty {
                    update(player.id) { $0.left = nil }
                    return
                }
                if let parsed = Ledger.chipsLeft(String(text.filter(\.isNumber))) {
                    update(player.id) { $0.left = parsed }
                }
            }
        )
    }

    private func applyPhoto(_ item: PhotosPickerItem, playerId: String) async {
        let seen = store.sessionGeneration
        photoError = ""
        defer {
            pickerItem = nil
            photoPlayerId = nil
            pickingPhoto = false
        }
        do {
            guard let data = try await item.loadTransferable(type: Data.self), let image = UIImage(data: data),
                  let dataURL = Avatar.jpegDataURL(from: image) else {
                photoError = "Could not use that image. Choose a smaller photo."
                return
            }
            guard store.sessionMatches(seen) else { return }
            update(playerId) { $0.avatar = dataURL }
            if let name = session.players.first(where: { $0.id == playerId })?.name,
               !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                _ = await store.saveAvatar(name: name, image: dataURL, seen: seen)
            }
        } catch {
            photoError = "Could not use that image. Choose a smaller photo."
        }
    }

    private func save() async {
        guard ready, !saving, hasBuyIn else { return }
        saving = true
        let seen = store.sessionGeneration
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let playedAt = formatter.string(from: Date())
        guard let game = Ledger.recordGame(Session(oneBuyIn: oneBuyIn, players: session.players), playedAt: playedAt, id: Ledger.newId(), title: gameName) else {
            saving = false
            return
        }
        for player in session.players {
            let name = player.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if let avatar = player.avatar, !avatar.isEmpty, !name.isEmpty {
                guard store.sessionMatches(seen) else {
                    saving = false
                    return
                }
                _ = await store.saveAvatar(name: name, image: avatar, seen: seen)
            }
        }
        guard store.sessionMatches(seen) else {
            saving = false
            return
        }
        error = ""
        let result = await store.saveGame(game, seen: seen)
        saving = false
        if result != .ok {
            error = "Could not save. This game is still here."
            return
        }
        session.players = []
        gameName = ""
        naming = false
        focusedPlayer = nil
        photoError = ""
        error = ""
        savedGameId = game.id
    }
}
