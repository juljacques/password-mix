import SwiftUI
import UniformTypeIdentifiers

struct OptionsView: View {
    @EnvironmentObject private var store: RecipeStore
    @EnvironmentObject private var lock: LockController
    @Environment(\.dismiss) private var dismiss

    @State private var pin = ""
    @State private var confirmPin = ""
    @State private var pinMessage = ""
    @State private var exportURL: URL?
    @State private var showImporter = false
    @State private var importMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Require passcode", isOn: passcodeBinding)
                    if store.settings.requirePasscode {
                        SecureField("New 4-digit passcode", text: $pin)
                            .keyboardType(.numberPad)
                        SecureField("Confirm passcode", text: $confirmPin)
                            .keyboardType(.numberPad)
                        Button("Save passcode") { savePasscode() }
                        if !pinMessage.isEmpty {
                            Text(pinMessage).foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Passcode")
                } footer: {
                    Text("The passcode stays on this iPhone. It is not the secret code used with the mixing rules.")
                }

                Section("Automatic lock") {
                    Picker("Lock after", selection: $store.settings.autoLockMinutes) {
                        Text("Off").tag(0)
                        Text("1 minute").tag(1)
                        Text("5 minutes").tag(5)
                    }
                    .disabled(!store.settings.requirePasscode)
                }

                Section {
                    Picker("Erase mixing rules after", selection: $store.settings.selfDestructAttempts) {
                        Text("Off").tag(0)
                        Text("5 failed attempts").tag(5)
                        Text("10 failed attempts").tag(10)
                    }
                    .disabled(!store.settings.requirePasscode)
                } header: {
                    Text("Self destruct")
                } footer: {
                    Text("Wrong passcodes can erase saved mixing rules from this iPhone. This cannot be undone.")
                }

                Section("Appearance") {
                    Picker("Appearance", selection: $store.settings.appearance) {
                        ForEach(Appearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Appearance")
                }

                Section("Secret code") {
                    Toggle("Blur secret code", isOn: $store.settings.blurSecretCode)
                }

                Section("Keyboard") {
                    Picker("Layout", selection: $store.settings.keyboardLayout) {
                        ForEach(KeyboardLayout.allCases) { layout in
                            Text(layout.title).tag(layout)
                        }
                    }
                }

                Section {
                    Button("Export mixing rules") { exportRecipes() }
                    Button("Import mixing rules") { showImporter = true }
                    if let exportURL {
                        ShareLink(item: exportURL) {
                            Text("Share exported file")
                        }
                    }
                    if !importMessage.isEmpty {
                        Text(importMessage).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("A backup contains mixing rules only. Passwords and secret codes are not included. The file stays wherever you save it.")
                }

                Section("About") {
                    Text("Password Mix rebuilds a password from mixing rules and a site. It does not store passwords, and it does not use the network.")
                    Text("Inspired by the recipe method from the 2015 iPhone app Password Chef. This is an independent app.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                importRecipes(result)
            }
            .background(WindowAppearance(appearance: store.settings.appearance))
            .preferredColorScheme(store.settings.appearance.colorScheme)
        }
    }

    private var passcodeBinding: Binding<Bool> {
        Binding(
            get: { store.settings.requirePasscode },
            set: { enabled in
                store.settings.requirePasscode = enabled
                if !enabled {
                    PasscodeStore.clear()
                    lock.unlock()
                }
            }
        )
    }

    private func savePasscode() {
        guard pin.count == 4, pin.allSatisfy(\.isNumber) else {
            pinMessage = "Use exactly 4 digits."
            return
        }
        guard pin == confirmPin else {
            pinMessage = "Those passcodes do not match."
            return
        }
        PasscodeStore.set(pin)
        pin = ""
        confirmPin = ""
        pinMessage = "Passcode saved on this iPhone."
    }

    private func exportRecipes() {
        do {
            let data = try store.exportData()
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("recipe-chef-recipes.json")
            try data.write(to: url, options: .atomic)
            exportURL = url
        } catch {
            importMessage = "Could not export mixing rules."
        }
    }

    private func importRecipes(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            guard url.startAccessingSecurityScopedResource() else {
                importMessage = "Could not open that file."
                return
            }
            defer { url.stopAccessingSecurityScopedResource() }
            let data = try Data(contentsOf: url)
            try store.importData(data)
            importMessage = "Mixing rules imported."
        } catch {
            importMessage = "That file is not a mixing rules backup."
        }
    }
}
