import SwiftUI

struct RecipeDetailView: View {
    @EnvironmentObject private var store: RecipeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let recipeID: UUID

    @State private var titleText = ""
    @State private var secretCode = ""
    @State private var showReport = false
    @State private var editing = false
    @State private var copied = false
    @State private var revealed = false
    @State private var justSaved = false
    @State private var secretRevealed = false
    @State private var swipedTitle: String?
    @State private var hintRevealed = false

    private var recipe: Recipe? {
        store.recipes.first { $0.id == recipeID }
    }

    var body: some View {
        Group {
            if let recipe {
                content(recipe)
            } else {
                ContentUnavailableView("Mixing rules deleted", systemImage: "trash")
            }
        }
        .navigationDestination(isPresented: $editing) {
            if let recipe {
                RecipeEditorView(recipe: recipe)
            }
        }
    }

    private func content(_ recipe: Recipe) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Last saved \(recipe.updatedAt.formatted(date: .long, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(Theme.pewter)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 16)

                sectionLine
                titlesSection(recipe)

                sectionLine
                recipeSection(recipe)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            generator(recipe)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 8)
                .background(Theme.paper)
        }
        .recipeScreen()
        .navigationTitle(recipe.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { editing = true }
            }
        }
        .sheet(isPresented: $showReport) {
            StrengthReportView(
                siteName: generatorInput(recipe),
                report: report(for: recipe),
                secretMissing: secretMissing(recipe)
            )
        }
    }

    private var sectionLine: some View {
        Rectangle()
            .fill(Theme.mist)
            .frame(height: 1)
            .padding(.vertical, 16)
            .accessibilityHidden(true)
    }

    private func titlesSection(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Sites")
                .noteHeading()
                .padding(.bottom, 4)
            if recipe.sites.isEmpty {
                Text("Saved sites appear here. You can also type a site in the generator.")
                    .font(.footnote)
                    .foregroundStyle(Theme.graphite)
            } else {
                ForEach(Array(recipe.sites.enumerated()), id: \.element) { index, site in
                    SwipeToDeleteRow(
                        title: site,
                        isOpen: swipedTitle == site,
                        onOpen: { swipedTitle = site },
                        onClose: { if swipedTitle == site { swipedTitle = nil } },
                        onUse: { useTitle(site) },
                        onDelete: { deleteTitle(site, from: recipe) }
                    )
                    if index < recipe.sites.count - 1 {
                        Rectangle()
                            .fill(Theme.mist)
                            .frame(height: 1)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }

    private func recipeSection(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mixing rules")
                .noteHeading()
            ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                Text("\(index + 1). \(step.sentence)")
                    .font(.body)
                    .foregroundStyle(Theme.ink)
            }
            if !recipe.note.isEmpty {
                Text(recipe.note)
                    .font(.body)
                    .foregroundStyle(Theme.graphite)
            }
        }
    }

    private func generator(_ recipe: Recipe) -> some View {
        let cooked = cookedPassword(recipe)
        let canCopy = !titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !cooked.password.isEmpty
            && !cooked.secretMissing

        return VStack(alignment: .leading, spacing: 10) {
            Text("Password generator")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.78))

            if recipe.usesSecretCode {
                generatorSecretField
                if !recipe.secretHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if hintRevealed {
                        Text(recipe.secretHint)
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.72))
                            .accessibilityLabel("Secret code hint, \(recipe.secretHint)")
                        Button("Hide secret code hint") { hintRevealed = false }
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(minHeight: 32, alignment: .leading)
                    } else {
                        Button("Show secret code hint") { hintRevealed = true }
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(minHeight: 32, alignment: .leading)
                            .accessibilityHint("Reveals the saved secret code hint")
                    }
                }
            }

            TextField("Site", text: $titleText, prompt: Text("Site").foregroundStyle(.white.opacity(0.62)))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textContentType(nil)
                .font(.title3)
                .foregroundStyle(.white)
                .tint(.white)
                .accessibilityLabel("Site")

            passwordLine(cooked, recipe: recipe)

            HStack(spacing: 12) {
                if canSave(recipe) {
                    Button(justSaved ? "Saved" : "Save site") {
                        saveTitle(recipe)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(minHeight: 44)
                    .accessibilityHint("Adds this site to the mixing rules. The secret code is not saved.")
                }
                Spacer(minLength: 8)
                if store.settings.blurSecretCode && cooked.needsSecret && !secretCode.isEmpty && !titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button(revealed ? "Hide" : "Show") { revealed.toggle() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(minWidth: 44, minHeight: 44)
                }
                Button {
                    copyPassword(cooked)
                } label: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Theme.ember, in: Circle())
                        .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                }
                .buttonStyle(PressableButtonStyle(reduceMotion: reduceMotion))
                .disabled(!canCopy)
                .opacity(canCopy ? 1 : 0.4)
                .accessibilityLabel(copied ? "Copied password" : "Copy password")
            }
            .buttonStyle(.plain)

            if canCopy {
                Button("Check strength") { showReport = true }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.78))
                    .frame(minHeight: 32, alignment: .leading)
            }
        }
        .padding(16)
        .background(Theme.plate, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }

    private var generatorSecretField: some View {
        HStack {
            ZStack(alignment: .leading) {
                TextField("Type your secret code", text: $secretCode, prompt: Text("Type your secret code").foregroundStyle(.white.opacity(0.62)))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.none)
                    .keyboardType(.asciiCapable)
                    .font(.title3)
                    .foregroundStyle(store.settings.blurSecretCode && !secretRevealed ? Color.clear : Color.white)
                    .tint(.white)
                    .accessibilityLabel("Secret code")
                    .accessibilityValue(store.settings.blurSecretCode && !secretRevealed ? "Hidden" : secretCode)
                if store.settings.blurSecretCode && !secretRevealed && !secretCode.isEmpty {
                    Text(String(repeating: "•", count: secretCode.count))
                        .font(.title3)
                        .foregroundStyle(.white)
                        .accessibilityHidden(true)
                }
            }
            if store.settings.blurSecretCode {
                Button(secretRevealed ? "Hide" : "Show") { secretRevealed.toggle() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(minWidth: 52, minHeight: 44)
            }
        }
    }

    private func passwordLine(_ cooked: CookResult, recipe: Recipe) -> some View {
        Group {
            if titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("Type a site to generate a password.")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.72))
            } else if cooked.secretMissing {
                Text("Enter the secret code to copy the password.")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.86))
            } else {
                Text(displayedPassword(cooked))
                    .font(.system(.title2, design: .monospaced).weight(.medium))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .contentTransition(reduceMotion ? .identity : .opacity)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: displayedPassword(cooked))
                    .accessibilityLabel("Password \(displayedPassword(cooked))")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func useTitle(_ site: String) {
        titleText = site
        justSaved = false
    }

    private func canSave(_ recipe: Recipe) -> Bool {
        let title = titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return false }
        return !recipe.sites.contains { $0.caseInsensitiveCompare(title) == .orderedSame }
    }

    private func saveTitle(_ recipe: Recipe) {
        let title = titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canSave(recipe) else { return }
        var updated = recipe
        updated.sites.append(title)
        store.upsert(updated)
        justSaved = true
    }

    private func deleteTitle(_ title: String, from recipe: Recipe) {
        var updated = recipe
        updated.sites.removeAll { $0 == title }
        store.upsert(updated)
        swipedTitle = nil
        if titleText == title {
            titleText = ""
        }
    }

    private func generatorInput(_ recipe: Recipe) -> String {
        recipe.siteHint.siteInput(for: titleText)
    }

    private func cookedPassword(_ recipe: Recipe) -> CookResult {
        RecipeEngine.cook(
            recipe: recipe,
            siteName: generatorInput(recipe),
            secretCode: secretCode,
            layout: store.settings.keyboardLayout
        )
    }

    private func report(for recipe: Recipe) -> RecipeReport {
        RecipeEngine.report(
            recipe: recipe,
            siteName: generatorInput(recipe),
            secretCode: secretCode,
            layout: store.settings.keyboardLayout
        )
    }

    private func secretMissing(_ recipe: Recipe) -> Bool {
        recipe.usesSecretCode && secretCode.isEmpty
    }

    private func displayedPassword(_ cooked: CookResult) -> String {
        if store.settings.blurSecretCode && !revealed && cooked.needsSecret {
            return cooked.pieces.map { piece in
                piece.isSecret ? String(repeating: "•", count: piece.text.count) : piece.text
            }.joined()
        }
        return cooked.password
    }

    private func copyPassword(_ cooked: CookResult) {
        guard !cooked.password.isEmpty, !cooked.secretMissing else { return }
        UIPasteboard.general.string = cooked.password
        withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.62)) {
            copied = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.86)) {
                copied = false
            }
        }
    }
}

private struct SwipeToDeleteRow: View {
    let title: String
    let isOpen: Bool
    var onOpen: () -> Void
    var onClose: () -> Void
    var onUse: () -> Void
    var onDelete: () -> Void

    @State private var dragOffset: CGFloat = 0

    private var offset: CGFloat {
        if isOpen { return -80 }
        return min(0, dragOffset)
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(role: .destructive, action: onDelete) {
                Text("Delete")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 80, height: 44)
                    .background(Color.red)
            }
            .opacity(offset < -12 ? 1 : 0)
            .accessibilityLabel("Delete \(title)")

            HStack(spacing: 12) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                Image(systemName: "arrow.down.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.ember)
                    .frame(width: 44, height: 44)
            }
            .padding(.leading, 0)
            .background(Theme.paper)
            .contentShape(Rectangle())
            .offset(x: offset)
            .onTapGesture {
                if isOpen {
                    onClose()
                } else {
                    onUse()
                }
            }
            .gesture(
                DragGesture(minimumDistance: 16)
                    .onChanged { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        dragOffset = value.translation.width
                        if value.translation.width < -24 { onOpen() }
                    }
                    .onEnded { value in
                        dragOffset = 0
                        if value.translation.width < -40 || isOpen && value.translation.width < 20 {
                            onOpen()
                        } else {
                            onClose()
                        }
                    }
            )
            .accessibilityLabel(title)
            .accessibilityHint("Fills the password generator with this site")
            .accessibilityAction(named: "Delete") { onDelete() }
        }
        .frame(minHeight: 44)
        .clipped()
    }
}
