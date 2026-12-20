import SwiftUI

struct RecipeDetailView: View {
    @EnvironmentObject private var store: RecipeStore
    let recipeID: UUID

    @State private var siteName = ""
    @State private var secretCode = ""
    @State private var showReport = false
    @State private var editing = false
    @State private var copiedSite: String?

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
        let result = RecipeEngine.cook(
            recipe: recipe,
            siteName: siteName,
            secretCode: secretCode,
            layout: store.settings.keyboardLayout
        )
        let report = RecipeEngine.report(
            recipe: recipe,
            siteName: siteName,
            secretCode: secretCode,
            layout: store.settings.keyboardLayout
        )

        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(recipe.createdAt.formatted(date: .long, time: .omitted))
                    .font(.footnote)
                    .foregroundStyle(Theme.pewter)
                    .frame(maxWidth: .infinity, alignment: .center)

                Text(recipe.hintText)
                    .font(.body)
                    .foregroundStyle(Theme.graphite)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 10) {
                    TextField("Name", text: $siteName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(nil)
                        .font(.title3)
                        .accessibilityLabel("Name")
                    if recipe.usesSecretCode {
                        SecureToggleField(title: "Secret code", text: $secretCode, blurred: store.settings.blurSecretCode)
                        if !recipe.secretHint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(recipe.secretHint)
                                .font(.body)
                                .foregroundStyle(Theme.graphite)
                                .accessibilityLabel("Secret code hint, \(recipe.secretHint)")
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(index + 1). \(step.sentence)")
                                .font(.body)
                                .foregroundStyle(Theme.ink)
                            if !siteName.isEmpty, index < result.pieces.count {
                                Text(preview(result.pieces[index]))
                                    .font(.body.monospaced())
                                    .foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    if !recipe.note.isEmpty {
                        Text(recipe.note)
                            .font(.body)
                            .foregroundStyle(Theme.graphite)
                            .padding(.top, 4)
                    }
                }

                if !recipe.sites.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Names")
                            .noteHeading()
                        ForEach(recipe.sites, id: \.self) { site in
                            HStack {
                                Button {
                                    siteName = recipe.siteHint.siteInput(for: site)
                                } label: {
                                    HStack {
                                        Text(site)
                                            .font(.body)
                                            .foregroundStyle(Theme.ink)
                                        Spacer()
                                        Text(recipe.siteHint.siteInput(for: site))
                                            .font(.body.monospaced())
                                            .foregroundStyle(Theme.graphite)
                                    }
                                    .frame(minHeight: 44)
                                }
                                .buttonStyle(.plain)
                                .accessibilityHint("Fills the name using this recipe’s hint")

                                if canCopy(recipe) {
                                    Button {
                                        copyPassword(for: site, recipe: recipe)
                                    } label: {
                                        Image(systemName: copiedSite == site ? "checkmark" : "doc.on.doc")
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(Theme.ember)
                                            .frame(width: 44, height: 44)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(copiedSite == site ? "Copied \(site)" : "Copy password for \(site)")
                                }
                            }
                        }
                    }
                    .padding(.top, 8)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .padding(.bottom, 280)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PasswordPlate(result: result, report: report, blurSecret: store.settings.blurSecretCode) {
                showReport = true
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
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
            StrengthReportView(siteName: siteName, report: report, secretMissing: result.secretMissing)
        }
    }

    private func canCopy(_ recipe: Recipe) -> Bool {
        !recipe.usesSecretCode || !secretCode.isEmpty
    }

    private func copyPassword(for site: String, recipe: Recipe) {
        let input = recipe.siteHint.siteInput(for: site)
        let cooked = RecipeEngine.cook(
            recipe: recipe,
            siteName: input,
            secretCode: secretCode,
            layout: store.settings.keyboardLayout
        )
        guard !cooked.password.isEmpty, !cooked.secretMissing else { return }
        UIPasteboard.general.string = cooked.password
        copiedSite = site
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            if copiedSite == site { copiedSite = nil }
        }
    }

    private func preview(_ piece: PasswordPiece) -> String {
        if piece.isSecret && store.settings.blurSecretCode {
            return String(repeating: "•", count: max(piece.text.count, piece.text.isEmpty ? 0 : 1))
        }
        return piece.text.isEmpty ? "—" : piece.text
    }
}
