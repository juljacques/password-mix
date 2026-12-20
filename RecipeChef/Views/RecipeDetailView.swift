import SwiftUI

struct RecipeDetailView: View {
    @EnvironmentObject private var store: RecipeStore
    let recipeID: UUID

    @State private var siteName = ""
    @State private var secretCode = ""
    @State private var showReport = false
    @State private var editing = false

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
            VStack(alignment: .leading, spacing: 14) {
                RecipeCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel(text: "Hint")
                        Text(recipe.hintText)
                            .font(.body)
                    }
                }

                if !recipe.sites.isEmpty {
                    RecipeCard {
                        VStack(alignment: .leading, spacing: 4) {
                            SectionLabel(text: "Names")
                            ForEach(recipe.sites, id: \.self) { site in
                                Button {
                                    siteName = recipe.siteHint.siteInput(for: site)
                                } label: {
                                    HStack {
                                        Text(site)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(Theme.ink)
                                        Spacer()
                                        Text(recipe.siteHint.siteInput(for: site))
                                            .font(.subheadline.monospaced())
                                            .foregroundStyle(Theme.graphite)
                                    }
                                    .frame(minHeight: 44)
                                }
                                .buttonStyle(.plain)
                                .accessibilityHint("Fills the name using this recipe’s hint")
                            }
                        }
                    }
                }

                RecipeCard {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionLabel(text: "Rebuild")
                        TextField("Name", text: $siteName)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textContentType(nil)
                            .font(.title3)
                            .accessibilityLabel("Name")
                        if recipe.usesSecretCode {
                            SecureToggleField(title: "Secret code", text: $secretCode, blurred: store.settings.blurSecretCode)
                        }
                    }
                }

                RecipeCard {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionLabel(text: "Steps")
                        ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(index + 1). \(step.sentence)")
                                if !siteName.isEmpty, index < result.pieces.count {
                                    Text(preview(result.pieces[index]))
                                        .font(.body.monospaced())
                                        .foregroundStyle(Theme.ink)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        if !recipe.note.isEmpty {
                            Text(recipe.note)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 280)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PasswordPlate(result: result, report: report, blurSecret: store.settings.blurSecretCode) {
                showReport = true
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(Theme.fog)
        }
        .recipeScreen()
        .navigationTitle(recipe.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { editing = true }
            }
        }
        .sheet(isPresented: $showReport) {
            StrengthReportView(siteName: siteName, report: report, secretMissing: result.secretMissing)
        }
    }

    private func preview(_ piece: PasswordPiece) -> String {
        if piece.isSecret && store.settings.blurSecretCode {
            return String(repeating: "•", count: max(piece.text.count, piece.text.isEmpty ? 0 : 1))
        }
        return piece.text.isEmpty ? "—" : piece.text
    }
}
