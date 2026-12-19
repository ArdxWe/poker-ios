import SwiftUI

struct DoorView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var creating = false
    @State private var password = ""
    @State private var legacy = false
    @State private var name = ""
    @State private var message = ""
    @State private var pending = false

    private var joinReady: Bool {
        legacy ? !password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty : password.count == ClubPassword.length
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 0) {
                    switcher("Join", on: !creating) {
                        creating = false
                        message = ""
                    }
                    switcher("Create", on: creating) {
                        creating = true
                        message = ""
                    }
                }
                .padding(4)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 12) {
                    if creating {
                        Text("Club name")
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.ink)
                        TextField("Friday night", text: $name)
                            .textFieldStyle(ClubFieldStyle())
                            .accessibilityIdentifier("club-name")
                        Text("A six-digit password is generated for your club.")
                            .foregroundStyle(Theme.muted)
                    } else {
                        Text("Club password")
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.ink)
                        PasswordField(value: $password, legacy: legacy)
                    }
                    if !message.isEmpty {
                        Text(message)
                            .foregroundStyle(Theme.danger)
                            .accessibilityIdentifier("door-message")
                    }
                    PrimaryButton(
                        label: pending ? (creating ? "Creating club…" : "Joining club…") : (creating ? "Create club" : "Join club"),
                        disabled: pending || (creating ? name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty : !joinReady)
                    ) {
                        Task { await submit() }
                    }
                    .accessibilityIdentifier(creating ? "create-club" : "join-club")
                    if !creating {
                        QuietButton(label: legacy ? "Use a six-digit password" : "Use an older password") {
                            legacy.toggle()
                            password = ""
                            message = ""
                        }
                    }
                }
                .padding(16)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(20)
        }
        .background(Theme.paper)
        .navigationTitle("Poker Club")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.feltDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func switcher(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(on ? Theme.felt : Color.clear)
                .foregroundStyle(on ? Theme.white : Theme.muted)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func submit() async {
        guard !pending else { return }
        pending = true
        message = ""
        defer { pending = false }
        if creating {
            switch await store.createClub(name) {
            case .ok:
                break
            case .name:
                message = "That club name is already used."
            case .empty:
                message = "Add a club name."
            case .offline, .failed:
                message = "Could not create the club. Try again."
            }
            return
        }
        switch await store.openClub(password) {
        case .ok:
            break
        case .missing:
            message = "No club for that password."
        case .offline:
            message = "Could not open the club. Try again."
        }
    }
}

struct PasswordField: View {
    @Binding var value: String
    var legacy: Bool

    var body: some View {
        if legacy {
            SecureField("Club password", text: $value)
                .textFieldStyle(ClubFieldStyle())
                .textContentType(.password)
                .accessibilityIdentifier("club-password")
        } else {
            ZStack {
                HStack(spacing: 8) {
                    ForEach(0..<ClubPassword.length, id: \.self) { index in
                        let active = min(value.count, ClubPassword.length - 1)
                        Text(index < value.count ? "●" : "")
                            .font(.system(size: 18))
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.field)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(index == active && value.count < ClubPassword.length ? Theme.felt : Theme.line, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                TextField("", text: digits)
                    .keyboardType(.numberPad)
                    .textContentType(.password)
                    .foregroundStyle(.clear)
                    .tint(.clear)
                    .accessibilityLabel("Club password")
                    .accessibilityIdentifier("club-password")
            }
        }
    }

    private var digits: Binding<String> {
        Binding(
            get: { value },
            set: { value = String($0.filter(\.isNumber).prefix(ClubPassword.length)) }
        )
    }
}

struct ClubFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(Theme.field)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .foregroundStyle(Theme.ink)
    }
}
