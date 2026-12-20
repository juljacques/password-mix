import SwiftUI

struct LockView: View {
    @EnvironmentObject private var store: RecipeStore
    @EnvironmentObject private var lock: LockController
    @State private var pin = ""
    @State private var shake = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "lock.fill")
                .font(.largeTitle)
                .foregroundStyle(Theme.ink)
                .accessibilityHidden(true)
            Text("Password Mix")
                .font(.system(.title).weight(.semibold))
                .tracking(-0.4)
                .foregroundStyle(Theme.ink)
            Text("Enter your passcode")
                .foregroundStyle(.secondary)
            HStack(spacing: 14) {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .fill(index < pin.count ? Color.primary : Color.clear)
                        .overlay(Circle().stroke(Color.secondary, lineWidth: 1))
                        .frame(width: 14, height: 14)
                }
            }
            .offset(x: shake ? -8 : 0)
            .accessibilityLabel("\(pin.count) of 4 digits entered")
            if store.settings.selfDestructAttempts > 0 {
                Text("Mixing rules are erased after \(store.settings.selfDestructAttempts) failed attempts.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            keypad
        }
        .padding(24)
        .recipeScreen()
    }

    private var keypad: some View {
        let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "delete"]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3), spacing: 16) {
            ForEach(keys, id: \.self) { key in
                if key.isEmpty {
                    Color.clear.frame(height: 64)
                } else {
                    Button {
                        tap(key)
                    } label: {
                        Group {
                            if key == "delete" {
                                Image(systemName: "delete.left")
                            } else {
                                Text(key).font(.title)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(Theme.paper, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                                .stroke(Theme.mist, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(key == "delete" ? "Delete" : key)
                }
            }
        }
    }

    private func tap(_ key: String) {
        if key == "delete" {
            if !pin.isEmpty { pin.removeLast() }
            return
        }
        guard pin.count < 4 else { return }
        pin.append(key)
        guard pin.count == 4 else { return }
        if PasscodeStore.verify(pin) {
            lock.unlock()
        } else {
            lock.registerFailure(settings: store.settings, store: store)
            pin = ""
            shake = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { shake = false }
        }
    }
}
