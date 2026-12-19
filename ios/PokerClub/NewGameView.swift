import PhotosUI
import SwiftUI
import UIKit

struct NewGameView: View {
    @EnvironmentObject private var store: ClubStore
    @Environment(\.dismiss) private var dismiss
    @State private var session = Session(oneBuyIn: 200, players: [])
    @State private var buyInText = "200"
    @State private var draftName = ""
    @State private var draftAvatar: String?
    @State private var gameName = ""
    @State private var naming = false
    @State private var saving = false
    @State private var error = ""
    @State private var photoError = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var pickingPhoto = false
    @State private var photoTarget: PhotoTarget?
    @State private var savedGameId: String?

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
    private var missingStacks: [String] {
        session.players.enumerated().compactMap { index, player in
            player.left == nil ? (player.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "player \(index + 1)" : player.name.trimmingCharacters(in: .whitespacesAndNewlines)) : nil
        }
    }
    private var ready: Bool { hasBuyIn && !missingNames && missingStacks.isEmpty && !session.players.isEmpty }
    private var balanceMessage: String {
        guard ready, summary.offBy != 0 else { return "" }
        return "\(Ledger.formatAmount(abs(summary.offBy))) \(summary.offBy > 0 ? "more" : "fewer") chips left than bought in."
    }

    var body: some View {
        if let savedGameId {
            GameDetailView(gameId: savedGameId)
        } else {
            form
        }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                setupCard
                if !session.players.isEmpty {
                    playerList
                }
                summaryGrid
                if !hasBuyIn { alert("Enter a buy-in amount greater than 0.") }
                if missingNames { alert("Enter a name for each player.") }
                if !missingStacks.isEmpty {
                    alert("Enter chips left for \(missingStacks.joined(separator: ", ")). Enter 0 for anyone who ran out of chips.")
                }
                if !balanceMessage.isEmpty { alert(balanceMessage) }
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
            guard let item, let target = photoTarget else { return }
            Task { await applyPhoto(item, target: target) }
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
            if !available.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Saved players")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                    ScrollView(.horizontal, showsIndicators: false) {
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
                            }
                        }
                    }
                }
            }
            HStack(alignment: .center, spacing: 10) {
                Button {
                    photoTarget = .draft
                    pickingPhoto = true
                } label: {
                    PlayerFace(name: draftName.isEmpty ? "Player" : draftName, src: draftAvatar)
                }
                .accessibilityLabel("Player photo")
                TextField("Player name", text: $draftName)
                    .textFieldStyle(ClubFieldStyle())
                    .accessibilityIdentifier("player-name")
                    .onSubmit { seat(draftName, avatar: draftAvatar) }
                PrimaryButton(label: "Add", disabled: draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, height: 48) {
                    seat(draftName, avatar: draftAvatar)
                }
                .accessibilityIdentifier("add-player")
                .frame(width: 88)
            }
            if !photoError.isEmpty { alert(photoError) }
        }
        .modifier(CardBackground())
    }

    private var playerList: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Color.clear.frame(width: 28, height: 1)
                Text("Player")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Buy-ins")
                    .frame(width: 100, alignment: .center)
                Text("Left")
                    .frame(width: 64, alignment: .center)
                Text("Remove")
                    .font(.system(size: 16, weight: .semibold))
                    .padding(.horizontal, 10)
                    .hidden()
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.muted)
            .padding(.bottom, 8)
            ForEach(session.players) { player in
                playerRow(player)
            }
        }
        .modifier(CardBackground())
    }

    private func playerRow(_ player: Player) -> some View {
        let net = hasBuyIn ? Ledger.playerNet(player, oneBuyIn: oneBuyIn) : nil
        return HStack(spacing: 6) {
            Button {
                photoTarget = .player(player.id)
                pickingPhoto = true
            } label: {
                PlayerFace(name: player.name.isEmpty ? "Player" : player.name, src: player.avatar ?? store.photoFor(player.name), size: 28)
            }
            .accessibilityLabel("Photo for \(player.name)")
            VStack(alignment: .leading, spacing: 1) {
                TextField("Name", text: nameBinding(player.id))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(net.map(Ledger.formatSigned) ?? "—")
                    .font(.system(size: 13, weight: .bold).monospacedDigit())
                    .foregroundStyle(Theme.tone(net))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                Button("−") {
                    if let next = Ledger.wholeNumber(player.buyIns - 1) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        update(player.id) { $0.buyIns = next }
                    }
                }
                .frame(width: 32, height: 40)
                .contentShape(Rectangle())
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
                .frame(width: 32, height: 40)
                .contentShape(Rectangle())
                .accessibilityLabel("Add a buy-in for \(player.name)")
            }
            .foregroundStyle(Theme.sand)
            .frame(width: 100, height: 40)
            .background(Theme.field)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            TextField("0", text: leftBinding(player))
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 15, weight: .semibold).monospacedDigit())
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: 64, height: 40)
                .background(Theme.field)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityLabel("Chips left for \(player.name)")
            QuietButton(label: "Remove", destructive: true) {
                session.players.removeAll { $0.id == player.id }
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .top) { Divider().overlay(Theme.line.opacity(0.32)) }
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            summaryItem("Buy-ins", Ledger.formatAmount(summary.totalBuyIns))
            summaryItem("Total in", hasBuyIn ? Ledger.formatAmount(summary.totalIn) : "—")
            summaryItem("Total left", Ledger.formatAmount(summary.totalLeft))
            summaryItem("Off by", ready || (hasBuyIn && missingStacks.isEmpty) ? Ledger.formatSigned(summary.offBy) : "—", tone: summary.offBy)
        }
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
                session.players = []
            }
            .frame(width: 108)
            PrimaryButton(label: "Record", disabled: !ready) { naming = true }
                .accessibilityIdentifier("record-game")
        }
    }

    private func summaryItem(_ label: String, _ value: String, tone: Int = 0) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 13)).foregroundStyle(Theme.muted)
            Text(value)
                .font(.system(size: 18, weight: .bold).monospacedDigit())
                .foregroundStyle(Theme.tone(tone))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func alert(_ text: String) -> some View {
        Text(text).foregroundStyle(Theme.danger)
    }

    private func seat(_ name: String, avatar: String?) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !seated.contains(trimmed.lowercased()) else { return }
        var player = Player(id: Ledger.newId(), name: trimmed, buyIns: 1, left: nil)
        if let avatar, !avatar.isEmpty { player.avatar = avatar }
        session.players.append(player)
        draftName = ""
        draftAvatar = nil
        naming = false
        if let avatar, !avatar.isEmpty {
            Task { _ = await store.saveAvatar(name: trimmed, image: avatar) }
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

    private func applyPhoto(_ item: PhotosPickerItem, target: PhotoTarget) async {
        photoError = ""
        defer {
            pickerItem = nil
            photoTarget = nil
            pickingPhoto = false
        }
        do {
            guard let data = try await item.loadTransferable(type: Data.self), let image = UIImage(data: data),
                  let dataURL = Avatar.jpegDataURL(from: image) else {
                photoError = "Could not use that image. Choose a smaller photo."
                return
            }
            switch target {
            case .draft:
                draftAvatar = dataURL
            case .player(let id):
                update(id) { $0.avatar = dataURL }
                if let name = session.players.first(where: { $0.id == id })?.name, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    _ = await store.saveAvatar(name: name, image: dataURL)
                }
            }
        } catch {
            photoError = "Could not use that image. Choose a smaller photo."
        }
    }

    private func save() async {
        guard ready, !saving, hasBuyIn else { return }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let playedAt = formatter.string(from: Date())
        guard let game = Ledger.recordGame(Session(oneBuyIn: oneBuyIn, players: session.players), playedAt: playedAt, id: Ledger.newId(), title: gameName) else { return }
        saving = true
        error = ""
        let result = await store.saveGame(game)
        saving = false
        if result != .ok {
            error = "Could not save. This game is still here."
            return
        }
        savedGameId = game.id
    }
}

private enum PhotoTarget: Equatable {
    case draft
    case player(String)
}
