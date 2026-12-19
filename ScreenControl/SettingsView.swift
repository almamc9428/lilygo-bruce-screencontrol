import SwiftUI

struct SettingsView: View {
    @Binding var host: String
    @Binding var user: String
    @Binding var refreshMs: Int
    let onConnect: (String) -> Void

    @State private var password = Keychain.load()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("bruce.local or 192.168.4.1", text: $host)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: { Text("Bruce address") } footer: {
                    Text("Start the WebUI on your Bruce device. It shows the address and login on its screen.")
                }
                Section("WebUI login") {
                    TextField("Username", text: $user)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password", text: $password)
                }
                Section {
                    Button {
                        Keychain.save(password)
                        onConnect(password)
                        dismiss()
                    } label: {
                        Text("Save & Connect").bold().frame(maxWidth: .infinity)
                    }
                    .disabled(host.isEmpty || user.isEmpty)
                }
                Section {
                    Text("Your iPhone must be on the same WiFi as Bruce, or connected to Bruce's own WiFi hotspot. Allow \"Local Network\" access when iOS asks.")
                        .font(.footnote).foregroundColor(.secondary)
                }
            }
            .navigationTitle("Connect to Bruce")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }
}
