import SwiftUI
import UIKit

struct PrimaryButton: View {
    var label: String
    var disabled = false
    var height: CGFloat = 52
    var action: () -> Void

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Text(label)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.navy)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(Theme.sand)
                .clipShape(RoundedRectangle(cornerRadius: 22))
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
                .foregroundStyle(destructive ? Theme.danger : Theme.sand)
                .frame(minHeight: 44)
                .padding(.horizontal, 10)
        }
        .disabled(disabled)
        .opacity(disabled ? 0.42 : 1)
    }
}

struct SecondaryButton: View {
    var label: String
    var destructive = false
    var disabled = false
    var height: CGFloat = 48
    var radius: CGFloat = 16
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(destructive ? Theme.danger : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(Theme.field)
                .clipShape(RoundedRectangle(cornerRadius: radius))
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
                    Theme.field
                    Text(Avatar.initials(name.isEmpty ? "?" : name))
                        .font(.system(size: size * 0.36, weight: .bold))
                        .foregroundStyle(Theme.sand)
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
            .clipShape(RoundedRectangle(cornerRadius: 22))
    }
}

struct ClubCrest: View {
    var size: CGFloat = 72

    var body: some View {
        Canvas { context, canvas in
            let unit = min(canvas.width, canvas.height) / 40
            let origin = CGPoint(x: canvas.width / 2 - 20 * unit, y: canvas.height / 2 - 20 * unit)
            drawCard(context, origin: origin, unit: unit, x: 13.6, y: 20.7, angle: -14, paper: Color(hex: 0xE8D3BC), ink: Color(hex: 0x90382D), heart: true)
            drawCard(context, origin: origin, unit: unit, x: 26.4, y: 19.4, angle: 12, paper: Color(hex: 0xFCF3E3), ink: Theme.navy, heart: false)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func drawCard(_ context: GraphicsContext, origin: CGPoint, unit: CGFloat, x: CGFloat, y: CGFloat, angle: Double, paper: Color, ink: Color, heart: Bool) {
        var card = context
        card.translateBy(x: origin.x + x * unit, y: origin.y + y * unit)
        card.rotate(by: .degrees(angle))
        card.scaleBy(x: unit, y: unit)
        let rect = CGRect(x: -10, y: -14, width: 20, height: 28)
        card.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(paper))
        card.stroke(Path(roundedRect: rect.insetBy(dx: 0.45, dy: 0.45), cornerRadius: 3.55), with: .color(Color(hex: 0xFFFEFA).opacity(0.5)), lineWidth: 0.9)
        card.fill(heart ? heartPath() : spadePath(), with: .color(ink))
    }

    private func heartPath() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 5.6))
        path.addCurve(to: CGPoint(x: -5.5, y: -2.3), control1: CGPoint(x: -1.1, y: 3.6), control2: CGPoint(x: -5.5, y: 0.5))
        path.addCurve(to: CGPoint(x: 0, y: -3.4), control1: CGPoint(x: -5.5, y: -5.8), control2: CGPoint(x: -1.4, y: -6.6))
        path.addCurve(to: CGPoint(x: 5.5, y: -2.3), control1: CGPoint(x: 1.4, y: -6.6), control2: CGPoint(x: 5.5, y: -5.8))
        path.addCurve(to: CGPoint(x: 0, y: 5.6), control1: CGPoint(x: 5.5, y: 0.5), control2: CGPoint(x: 1.1, y: 3.6))
        return path
    }

    private func spadePath() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: -6.3))
        path.addCurve(to: CGPoint(x: -5.5, y: 0.8), control1: CGPoint(x: -1.4, y: -4), control2: CGPoint(x: -5.5, y: -1.7))
        path.addCurve(to: CGPoint(x: -0.4, y: 2.4), control1: CGPoint(x: -5.5, y: 4), control2: CGPoint(x: -2.3, y: 4.6))
        path.addQuadCurve(to: CGPoint(x: -2.8, y: 6.1), control: CGPoint(x: -0.6, y: 4.8))
        path.addQuadCurve(to: CGPoint(x: 2.8, y: 6.1), control: CGPoint(x: 0, y: 5.5))
        path.addQuadCurve(to: CGPoint(x: 0.4, y: 2.4), control: CGPoint(x: 0.6, y: 4.8))
        path.addCurve(to: CGPoint(x: 5.5, y: 0.8), control1: CGPoint(x: 2.3, y: 4.6), control2: CGPoint(x: 5.5, y: 4))
        path.addCurve(to: CGPoint(x: 0, y: -6.3), control1: CGPoint(x: 5.5, y: -1.7), control2: CGPoint(x: 1.4, y: -4))
        return path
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
                        Text("\(Ledger.buyInLabel(player.buyIns)) · \(Ledger.formatAmount(player.left)) left")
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
            .overlay(alignment: .top) { Divider().overlay(Theme.line.opacity(0.32)) }
            if !game.title.isEmpty {
                Text(Ledger.formatPlayedAt(game.playedAt))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
        }
        .modifier(CardBackground())
    }
}

struct ShareButton: View {
    let label: String
    @Binding var notice: String
    var stillValid: () -> Bool = { true }
    let content: () async -> ShareContent?
    @EnvironmentObject private var store: ClubStore
    @State private var busy = false

    var body: some View {
        Button {
            guard let epoch = store.beginShare() else { return }
            let seen = store.sessionGeneration
            busy = true
            Task {
                let shared = await content()
                defer {
                    busy = false
                    store.endShare(epoch)
                }
                guard store.sessionMatches(seen), store.status == .ready, stillValid() else { return }
                let message = await SharePresenter.present(shared, isBusy: { store.removing }) {
                    store.sessionMatches(seen) && store.status == .ready && stillValid()
                }
                if notice.isEmpty, !message.isEmpty {
                    notice = message
                }
            }
        } label: {
            Group {
                if busy {
                    ProgressView()
                } else {
                    Label(label, systemImage: "arrowshape.turn.up.right")
                        .labelStyle(.iconOnly)
                }
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .disabled(store.sharing || busy)
        .accessibilityLabel(busy ? "Creating share link" : label)
    }
}

enum SharePresenter {
    @MainActor
    static func present(
        _ content: ShareContent?,
        isBusy: @escaping () -> Bool = { false },
        isCurrent: @escaping () -> Bool = { true }
    ) async -> String {
        guard isCurrent() else { return "" }
        guard let content else { return "Could not create a share link." }
        for _ in 0..<150 {
            guard isCurrent() else { return "" }
            guard let root = currentRoot() else { return "Could not open the share sheet." }
            if alertIsPresented(from: root) || isBusy() {
                try? await Task.sleep(nanoseconds: 200_000_000)
                continue
            }
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard isCurrent() else { return "" }
            guard let settled = currentRoot() else { return "Could not open the share sheet." }
            if alertIsPresented(from: settled) || isBusy() { continue }
            break
        }
        guard isCurrent() else { return "" }
        guard let root = currentRoot() else { return "Could not open the share sheet." }
        if isBusy() {
            return "Wait for the removal to finish, then share again."
        }
        if alertIsPresented(from: root) {
            return "Close the open dialog, then share again."
        }
        var presenter = root
        while let presented = presenter.presentedViewController {
            if presented is UIActivityViewController { return "" }
            if presented is UIAlertController { return "Close the open dialog, then share again." }
            presenter = presented
        }
        let item: String
        switch content {
        case .link(let url):
            UIPasteboard.general.string = url
            item = url
        case .summary(let text):
            item = text
        }
        let controller = UIActivityViewController(activityItems: [item], applicationActivities: nil)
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
        return ""
    }

    @MainActor
    static func waitUntilClear() async {
        for _ in 0..<25 {
            guard let root = currentRoot(), alertIsPresented(from: root) else { return }
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
    }

    @MainActor
    private static func currentRoot() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        let window = scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first
        return window?.rootViewController
    }

    @MainActor
    private static func alertIsPresented(from root: UIViewController) -> Bool {
        var presenter = root
        while let presented = presenter.presentedViewController {
            if presented is UIAlertController { return true }
            presenter = presented
        }
        return false
    }
}
