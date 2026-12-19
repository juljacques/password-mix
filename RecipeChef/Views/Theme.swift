import SwiftUI

enum Theme {
    static let vault = Color("Vault")
    static let plate = Color("Plate")
    static let paper = Color("Paper")
}

struct PressableButtonStyle: ButtonStyle {
    var reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

extension View {
    func recipeScreen() -> some View {
        self
            .background(Color(.systemGroupedBackground))
    }
}
