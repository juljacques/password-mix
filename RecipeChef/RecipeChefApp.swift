import SwiftUI
import UIKit

@main
struct RecipeChefApp: App {
    @StateObject private var store = RecipeStore()
    @StateObject private var lock = LockController()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(lock)
                .tint(Color("AccentColor"))
                .preferredColorScheme(store.settings.appearance.colorScheme)
                .onAppear { applyAppearance(store.settings.appearance) }
                .onChange(of: store.settings.appearance) { _, appearance in
                    applyAppearance(appearance)
                }
        }
        .onChange(of: scenePhase) { _, phase in
            lock.handle(phase: phase, settings: store.settings)
        }
    }

    private func applyAppearance(_ appearance: Appearance) {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = .unspecified
                let systemStyle = windowScene.traitCollection.userInterfaceStyle
                let style = appearance == .system ? systemStyle : appearance.interfaceStyle
                window.overrideUserInterfaceStyle = appearance == .system ? .unspecified : style
                var controller = window.rootViewController
                while let current = controller {
                    current.overrideUserInterfaceStyle = style
                    controller = current.presentedViewController
                }
            }
        }
    }
}

@MainActor
final class LockController: ObservableObject {
    @Published var isLocked = false
    @Published var failedAttempts = 0
    private var backgroundedAt: Date?

    func prepare(settings: AppSettings) {
        isLocked = settings.requirePasscode && PasscodeStore.hasPasscode
    }

    func unlock() {
        isLocked = false
        failedAttempts = 0
        backgroundedAt = nil
    }

    func registerFailure(settings: AppSettings, store: RecipeStore) {
        failedAttempts += 1
        if settings.selfDestructAttempts > 0, failedAttempts >= settings.selfDestructAttempts {
            store.deleteAllRecipes()
            failedAttempts = 0
        }
    }

    func handle(phase: ScenePhase, settings: AppSettings) {
        guard settings.requirePasscode, PasscodeStore.hasPasscode else {
            isLocked = false
            return
        }
        switch phase {
        case .background, .inactive:
            if backgroundedAt == nil { backgroundedAt = Date() }
            if settings.autoLockMinutes == 0 {
                // Lock only after leaving the app, not during a brief inactive flicker,
                // unless the user asked for immediate lock. Immediate is represented by 0
                // when passcode is on and auto-lock is off: stay unlocked until relaunch.
            }
        case .active:
            if let backgroundedAt, settings.autoLockMinutes > 0 {
                let elapsed = Date().timeIntervalSince(backgroundedAt)
                if elapsed >= Double(settings.autoLockMinutes * 60) {
                    isLocked = true
                }
            }
            self.backgroundedAt = nil
        @unknown default:
            break
        }
    }
}
