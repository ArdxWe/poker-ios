import SwiftUI

struct DoorView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var creating = false
    @State private var password = ""
    @State private var legacy = false
    @State private var visible = false
    @State private var name = ""
    @State private var message = ""
    @State private var pending = false

    private var joinReady: Bool {
        legacy ? !password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty : password.count == ClubPassword.length
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 4) {
                    ClubCrest(size: 78)
                    Text("Homepoker")
                        .font(Theme.display(44))
                        .foregroundStyle(Theme.ivory)
                        .lineLimit(1)
                        .minimumScaleFactor(0.35)
                    Text("A little luck, a lot of laughter.")
                        .font(Theme.display(18))
                        .foregroundStyle(Color(hex: 0xFFF9F0))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 28)
                .padding(.bottom, 18)

                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 0) {
                        switcher("Join club", on: !creating) {
                            creating = false
                            message = ""
                            visible = false
                        }
                        switcher("Create club", on: creating) {
                            creating = true
                            message = ""
                            visible = false
                        }
                    }
                    .padding(4)
                    .background(Theme.field)
                    .clipShape(RoundedRectangle(cornerRadius: 22))

                    if creating {
                        TextField("Club name", text: $name)
                            .textFieldStyle(ClubFieldStyle())
                            .accessibilityIdentifier("club-name")
                        Text("You’ll get a six-digit password to share with your players.")
                            .foregroundStyle(Theme.muted)
                    } else {
                        HStack {
                            Text(legacy ? "Club password" : "Six-digit password")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Theme.ink)
                            Spacer()
                            Button(visible ? "Hide" : "Show") { visible.toggle() }
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.sand)
                        }
                        PasswordField(value: $password, legacy: legacy, visible: visible)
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
                            visible = false
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 28)
            }
        }
        .clubScreen()
        .toolbar(.hidden, for: .navigationBar)
    }

    private func switcher(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(on ? Theme.ivory : Color.clear)
                .foregroundStyle(on ? Theme.navy : Theme.muted)
                .clipShape(RoundedRectangle(cornerRadius: 18))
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
    var visible = false

    var body: some View {
        if legacy {
            Group {
                if visible {
                    TextField("Club password", text: $value)
                } else {
                    SecureField("Club password", text: $value)
                }
            }
            .textFieldStyle(ClubFieldStyle())
            .textContentType(.password)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .accessibilityIdentifier("club-password")
        } else {
            ZStack {
                HStack(spacing: 7) {
                    ForEach(0..<ClubPassword.length, id: \.self) { index in
                        let active = min(value.count, ClubPassword.length - 1)
                        Text(index < value.count ? (visible ? String(value[value.index(value.startIndex, offsetBy: index)]) : "•") : "")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(index == active && value.count < ClubPassword.length ? Theme.sand : Theme.line, lineWidth: index == active && value.count < ClubPassword.length ? 2 : 1)
                            )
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
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line.opacity(0.7), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .foregroundStyle(Theme.ink)
    }
}
