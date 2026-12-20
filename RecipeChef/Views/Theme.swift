import SwiftUI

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
