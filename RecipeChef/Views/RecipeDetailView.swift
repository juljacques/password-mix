import SwiftUI

struct RecipeDetailView: View {
    @EnvironmentObject private var store: RecipeStore
    let recipeID: UUID

    @State private var siteName = ""
    @State private var secretCode = ""
    @State private var showReport = false
    @State private var editing = false
    @State private var copiedID: String?
    @State private var showSteps = false

    private var recipe: Recipe? {
        store.recipes.first { $0.id == recipeID }
    }

    var body: some View {
        Group {
            if let recipe {
                content(recipe)
            } else {
                ContentUnavailableView("Recipe deleted", systemImage: "trash")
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
            VStack(alignment: .leading, spacing: 24) {
                Text(recipe.createdAt.formatted(date: .long, time: .omitted))
                    .font(.footnote)
                    .foregroundStyle(Theme.pewter)
                    .frame(maxWidth: .infinity, alignment: .center)

                if recipe.usesSecretCode {
                    secretSection(recipe)
                }

                if recipe.sites.isEmpty {
                    typedNameSection(recipe, heading: "Name", prompt: recipe.hintText)
                } else {
                    savedNames(recipe)
                    typedNameSection(recipe, heading: "Another name", prompt: recipe.hintText)
                }

                recipeReference(recipe)

                if !secretMissing(recipe), !reportSite(recipe).isEmpty {
                    Button("Check strength") { showReport = true }
                        .font(.body)
                        .foregroundStyle(Theme.ember)
                        .frame(minHeight: 44, alignment: .leading)
                        .accessibilityHint("Opens the password strength check for this recipe")
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .leading)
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
                siteName: reportSite(recipe),
                report: report(for: recipe),
                secretMissing: secretMissing(recipe)
            )
        }
    }

    private func secretSection(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Secret code")
                .noteHeading()
            SecureToggleField(title: "Secret code", text: $secretCode, blurred: store.settings.blurSecretCode)
                .font(.title3)
            if !recipe.secretHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(recipe.secretHint)
                    .font(.body)
                    .foregroundStyle(Theme.graphite)
                    .accessibilityLabel("Secret code hint, \(recipe.secretHint)")
            }
            if secretCode.isEmpty {
                Text(recipe.sites.isEmpty ? "Type the secret code to show the password." : "Type the secret code to show each password.")
                    .font(.body)
                    .foregroundStyle(Theme.graphite)
            }
        }
    }

    private func savedNames(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Passwords")
                .noteHeading()
            ForEach(recipe.sites, id: \.self) { site in
                savedNameRow(site, recipe: recipe)
            }
        }
    }

    private func typedNameSection(_ recipe: Recipe, heading: String, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(heading)
                .noteHeading()
            Text(prompt)
                .font(.body)
                .foregroundStyle(Theme.graphite)
                .fixedSize(horizontal: false, vertical: true)
            TextField("Name", text: $siteName)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textContentType(nil)
                .font(.title3)
                .accessibilityLabel(heading)
            if !siteName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !secretMissing(recipe) {
                passwordRow(
                    cooked: RecipeEngine.cook(
                        recipe: recipe,
                        siteName: siteName,
                        secretCode: secretCode,
                        layout: store.settings.keyboardLayout
                    ),
                    copyID: "typed",
                    copyName: siteName
                )
            }
        }
    }

    private func savedNameRow(_ site: String, recipe: Recipe) -> some View {
        let cooked = cookedPassword(for: site, recipe: recipe)
        return VStack(alignment: .trailing, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(site)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                if !secretMissing(recipe) {
                    passwordText(cooked)
                }
            }
            .frame(minHeight: 28)
            if !secretMissing(recipe) {
                copyControl(cooked: cooked, copyID: site, copyName: site)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func passwordRow(cooked: CookResult, copyID: String, copyName: String) -> some View {
        Group {
            if cooked.secretMissing {
                Text("Password hidden until the secret code is entered")
                    .font(.body)
                    .foregroundStyle(Theme.pewter)
            } else if cooked.password.isEmpty {
                Text("No password yet")
                    .font(.body)
                    .foregroundStyle(Theme.pewter)
            } else {
                VStack(alignment: .trailing, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("Password")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.ink)
                        Spacer(minLength: 8)
                        passwordText(cooked)
                    }
                    copyControl(cooked: cooked, copyID: copyID, copyName: copyName)
                }
            }
        }
    }

    private func passwordText(_ cooked: CookResult) -> some View {
        Text(cooked.password.isEmpty ? "No password yet" : displayedPassword(cooked))
            .font(.body.monospaced())
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.trailing)
            .textSelection(.enabled)
            .accessibilityLabel(cooked.password.isEmpty ? "No password yet" : "Password \(displayedPassword(cooked))")
    }

    private func copyControl(cooked: CookResult, copyID: String, copyName: String) -> some View {
        Button(copiedID == copyID ? "Copied" : "Copy password") {
            copyPassword(cooked, id: copyID)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.ember)
        .buttonStyle(.plain)
        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
        .contentShape(Rectangle())
        .disabled(cooked.password.isEmpty || cooked.secretMissing)
        .accessibilityLabel(copiedID == copyID ? "Copied password for \(copyName)" : "Copy password for \(copyName)")
    }

    private func recipeReference(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            DisclosureGroup(isExpanded: $showSteps) {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        Text("\(index + 1). \(step.sentence)")
                            .font(.body)
                            .foregroundStyle(Theme.ink)
                    }
                    if !recipe.note.isEmpty {
                        Text(recipe.note)
                            .font(.body)
                            .foregroundStyle(Theme.graphite)
                            .padding(.top, 4)
                    }
                }
                .padding(.top, 8)
            } label: {
                Text("How this recipe works")
                    .noteHeading()
            }
            .tint(Theme.ink)
        }
    }

    private func secretMissing(_ recipe: Recipe) -> Bool {
        recipe.usesSecretCode && secretCode.isEmpty
    }

    private func reportSite(_ recipe: Recipe) -> String {
        let typed = siteName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty { return typed }
        guard let first = recipe.sites.first else { return "" }
        return recipe.siteHint.siteInput(for: first)
    }

    private func report(for recipe: Recipe) -> RecipeReport {
        RecipeEngine.report(
            recipe: recipe,
            siteName: reportSite(recipe),
            secretCode: secretCode,
            layout: store.settings.keyboardLayout
        )
    }

    private func cookedPassword(for site: String, recipe: Recipe) -> CookResult {
        RecipeEngine.cook(
            recipe: recipe,
            siteName: recipe.siteHint.siteInput(for: site),
            secretCode: secretCode,
            layout: store.settings.keyboardLayout
        )
    }

    private func displayedPassword(_ cooked: CookResult) -> String {
        guard store.settings.blurSecretCode, cooked.needsSecret else { return cooked.password }
        return cooked.pieces.map { piece in
            piece.isSecret ? String(repeating: "•", count: piece.text.count) : piece.text
        }.joined()
    }

    private func copyPassword(_ cooked: CookResult, id: String) {
        guard !cooked.password.isEmpty, !cooked.secretMissing else { return }
        UIPasteboard.general.string = cooked.password
        copiedID = id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            if copiedID == id { copiedID = nil }
        }
    }
}
