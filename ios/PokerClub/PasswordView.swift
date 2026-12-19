import SwiftUI
import UIKit

struct PasswordView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(store.issuedPassword ?? "")
                    .font(.system(size: 40, weight: .bold).monospacedDigit())
                    .tracking(6)
                    .foregroundStyle(Theme.ink)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("issued-password")
                QuietButton(label: copied ? "Copied" : "Copy") {
                    UIPasteboard.general.string = store.issuedPassword ?? ""
                    copied = true
                }
                Text("Save this password. Anyone with it can join and edit games\(store.club.map { " in \($0.name)" } ?? "").")
                    .foregroundStyle(Theme.muted)
                PrimaryButton(label: "Enter club") {
                    store.acknowledgePassword()
                }
                .accessibilityIdentifier("enter-club")
            }
            .padding(20)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.paper)
        .navigationTitle("Club password")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbarBackground(Theme.feltDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
