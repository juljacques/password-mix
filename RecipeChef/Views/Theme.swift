import SwiftUI
import UIKit

enum Theme {
    static let paper = Color("Paper")
    static let fog = Color("Fog")
    static let ink = Color("Ink")
    static let graphite = Color("Graphite")
    static let pewter = Color("Pewter")
    static let mist = Color("Mist")
    static let plate = Color("Plate")
    static let ember = Color("AccentColor")
    static let cardRadius: CGFloat = 12
}

struct PressableButtonStyle: ButtonStyle {
    var reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct RecipeCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.medium))
            .tracking(-0.1)
            .foregroundStyle(Theme.pewter)
    }
}

struct WindowAppearance: UIViewRepresentable {
    var appearance: Appearance

    func makeUIView(context: Context) -> AppearanceView {
        let view = AppearanceView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.appearance = appearance
        return view
    }

    func updateUIView(_ view: AppearanceView, context: Context) {
        view.appearance = appearance
        view.apply()
    }
}

final class AppearanceView: UIView {
    var appearance: Appearance = .system

    override func didMoveToWindow() {
        super.didMoveToWindow()
        apply()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard appearance == .system else { return }
        apply()
    }

    func apply() {
        DispatchQueue.main.async { [weak self] in
            guard let self, let window = self.window else { return }
            window.overrideUserInterfaceStyle = .unspecified
            let systemStyle = window.windowScene?.traitCollection.userInterfaceStyle ?? .unspecified
            let style = self.appearance == .system ? systemStyle : self.appearance.interfaceStyle
            window.overrideUserInterfaceStyle = self.appearance == .system ? .unspecified : style
            var controller = window.rootViewController
            while let current = controller {
                current.overrideUserInterfaceStyle = self.appearance == .system ? .unspecified : style
                controller = current.presentedViewController
            }
            if self.appearance == .system, style != .unspecified {
                var presented = window.rootViewController
                while let current = presented {
                    if current.traitCollection.userInterfaceStyle != style {
                        current.overrideUserInterfaceStyle = style
                    }
                    presented = current.presentedViewController
                }
            }
        }
    }
}

extension View {
    func recipeScreen() -> some View {
        background(Theme.fog)
    }

    func cardSurface() -> some View {
        background(Theme.paper, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .stroke(Theme.mist, lineWidth: 1)
            )
    }

    func mixTitle() -> some View {
        font(.system(.largeTitle, design: .default).weight(.semibold))
            .tracking(-0.8)
            .foregroundStyle(Theme.ink)
    }
}
