import SwiftUI

struct PasswordPlate: View {
    let result: CookResult
    let report: RecipeReport
    var blurSecret: Bool
    var onReport: () -> Void
    @State private var revealed = false
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Generated password")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
                Spacer()
                if report.approved {
                    Label("Approved", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white)
                }
            }

            passwordText
                .font(.system(.title2, design: .monospaced).weight(.medium))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(accessibilityPassword)

            strengthBar

            HStack(spacing: 12) {
                Text(RecipeEngine.strengthLabel(for: report.current, secretMissing: result.secretMissing))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer(minLength: 8)
                if blurSecret && result.needsSecret {
                    Button(revealed ? "Hide" : "Show") { revealed.toggle() }
                        .foregroundStyle(.white)
                        .frame(minWidth: 44, minHeight: 44)
                }
                Button(copied ? "Copied" : "Copy") {
                    UIPasteboard.general.string = result.password
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copied = false }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(Theme.ember, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
                .disabled(result.password.isEmpty || result.secretMissing)
                .opacity(result.password.isEmpty || result.secretMissing ? 0.45 : 1)
            }
            .buttonStyle(.plain)

            Button(action: onReport) {
                Text("100-name report  \(String(format: "%.2f", report.average)) / 4")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.78))
                    .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Strength report, 100-name average \(String(format: "%.2f", report.average)) out of 4")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.plate, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }

    private var passwordText: some View {
        Group {
            if result.password.isEmpty {
                Text("Add a step to start")
                    .foregroundStyle(.white.opacity(0.45))
            } else if blurSecret && !revealed && result.needsSecret {
                Text(masked)
            } else {
                Text(result.password)
            }
        }
    }

    private var masked: String {
        result.pieces.map { piece in
            piece.isSecret ? String(repeating: "•", count: piece.text.count) : piece.text
        }.joined()
    }

    private var accessibilityPassword: String {
        if result.secretMissing { return "Secret code required" }
        if blurSecret && !revealed && result.needsSecret { return "Password hidden" }
        return result.password.isEmpty ? "No password yet" : result.password
    }

    private var strengthBar: some View {
        GeometryReader { proxy in
            let fraction = result.secretMissing ? 0 : CGFloat(report.current.score) / 4
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.16))
                if fraction > 0 {
                    Capsule()
                        .fill(.white)
                        .frame(width: max(8, proxy.size.width * fraction))
                }
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
