import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: RecipeStore
    @EnvironmentObject private var lock: LockController

    var body: some View {
        Group {
            if lock.isLocked {
                LockView()
            } else if !store.settings.hasSeenIntro {
                IntroView()
            } else {
                RecipeListView()
            }
        }
        .background(WindowAppearance(appearance: store.settings.appearance))
        .onAppear { lock.prepare(settings: store.settings) }
    }
}

struct IntroView: View {
    @EnvironmentObject private var store: RecipeStore

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Spacer()
                Text("Password Mix")
                    .mixTitle()
                SectionLabel(text: "On this iPhone")
                Text("Write mixing rules once. Use the letters in each site to rebuild a different password, without saving the password itself.")
                    .font(.body)
                    .foregroundStyle(Theme.graphite)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 12) {
                    Label("Mixing rules stay on this iPhone.", systemImage: "iphone")
                    Label("Your secret code is never saved.", systemImage: "eye.slash")
                    Label("Nothing is sent to a server.", systemImage: "wifi.slash")
                }
                .font(.body)
                Spacer()
                Button {
                    store.settings.hasSeenIntro = true
                } label: {
                    Text("Write mixing rules")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityHint("Opens your mixing rules")
            }
            .padding(24)
            .recipeScreen()
        }
    }
}
