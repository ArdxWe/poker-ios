import SwiftUI
import UIKit

struct PrimaryButton: View {
    var label: String
    var disabled = false
    var action: () -> Void

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Text(label)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Theme.felt)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(disabled)
        .opacity(disabled ? 0.42 : 1)
    }
}

struct QuietButton: View {
    var label: String
    var destructive = false
    var disabled = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(destructive ? Theme.danger : Theme.felt)
                .frame(minHeight: 44)
                .padding(.horizontal, 10)
        }
        .disabled(disabled)
        .opacity(disabled ? 0.42 : 1)
    }
}

struct PlayerFace: View {
    var name: String
    var src: String?
    var size: CGFloat = 36

    var body: some View {
        Group {
            if let image = Avatar.uiImage(from: src) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Theme.feltSoft
                    Text(Avatar.initials(name.isEmpty ? "?" : name))
                        .font(.system(size: size * 0.36, weight: .bold))
                        .foregroundStyle(Theme.feltDeep)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct HandTable: View {
    var game: Game
    var photoFor: (String) -> String?

    var body: some View {
        let players = Ledger.playersByNet(game.players)
        let buyIns = players.reduce(0) { $0 + $1.buyIns }
        let net = players.reduce(0) { $0 + $1.net }
        VStack(alignment: .leading, spacing: 12) {
            Text("Buy-in \(Ledger.formatAmount(game.oneBuyIn)) each")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
            ForEach(players, id: \.name) { player in
                HStack(spacing: 12) {
                    PlayerFace(name: player.name, src: photoFor(player.name))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.name)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        Text("\(player.buyIns) buy-ins · \(Ledger.formatAmount(player.left)) left")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(Ledger.formatSigned(player.net))
                        .font(.system(size: 17, weight: .bold).monospacedDigit())
                        .foregroundStyle(Theme.tone(player.net))
                }
            }
            HStack {
                Text("Total")
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text(Ledger.formatAmount(buyIns))
                    .foregroundStyle(Theme.muted)
                    .monospacedDigit()
                Text(Ledger.formatSigned(net))
                    .font(.system(size: 17, weight: .bold).monospacedDigit())
                    .foregroundStyle(Theme.tone(net))
            }
            .padding(.top, 12)
            .overlay(alignment: .top) { Divider().overlay(Theme.line) }
            if !game.title.isEmpty {
                Text(Ledger.formatPlayedAt(game.playedAt))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
        }
        .modifier(CardBackground())
    }
}

enum SharePresenter {
    static func present(_ url: String) {
        UIPasteboard.general.string = url
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let window = scene.windows.first(where: \.isKeyWindow) ?? scene.windows.first,
              var presenter = window.rootViewController else { return }
        while let presented = presenter.presentedViewController {
            presenter = presented
        }
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let popover = controller.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(
                x: presenter.view.bounds.midX,
                y: presenter.view.bounds.midY,
                width: 1,
                height: 1
            )
            popover.permittedArrowDirections = []
        }
        presenter.present(controller, animated: true)
    }
}
