import SwiftUI
import UIKit

struct PasswordView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Your club is ready")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text("Save this password. Anyone with it can join and edit the club.")
                    .foregroundStyle(Theme.muted)
                VStack(spacing: 8) {
                    Text("CLUB PASSWORD")
                        .font(.system(size: 13, weight: .semibold))
                        .tracking(2)
                        .foregroundStyle(Theme.sand)
                    Text(store.issuedPassword ?? "")
                        .font(.system(size: 34, weight: .bold).monospacedDigit())
                        .tracking(5)
                        .foregroundStyle(Theme.white)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("issued-password")
                    SecondaryButton(label: copied ? "Copied" : "Copy", height: 52, radius: 22) {
                        UIPasteboard.general.string = store.issuedPassword ?? ""
                        copied = true
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 22))
                PrimaryButton(label: "Enter club") {
                    store.acknowledgePassword()
                }
                .accessibilityIdentifier("enter-club")
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clubScreen()
        .navigationTitle("Club password")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
    }
}
