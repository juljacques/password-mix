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

        return ZStack(alignment: .bottom) {
          ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Site-name hint")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(recipe.hintText)
                        .font(.body)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                if !recipe.sites.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Sites that use this recipe")
                            .font(.headline)
                        ForEach(recipe.sites, id: \.self) { site in
                            Button {
                                siteName = recipe.siteHint.siteInput(for: site)
                            } label: {
                                HStack {
                                    Text(site)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text(recipe.siteHint.siteInput(for: site))
                                        .font(.subheadline.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                                .frame(minHeight: 44)
                            }
                            .accessibilityHint("Fills the site name using this recipe’s hint")
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Site name")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("facebook", text: $siteName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(nil)
                        .font(.title3)
                        .accessibilityLabel("Site name")
                    if recipe.usesSecretCode {
                        Text("Secret code")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        SecureToggleField(title: "Secret code", text: $secretCode, blurred: store.settings.blurSecretCode)
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Follow the steps")
                        .font(.headline)
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(index + 1). \(step.sentence)")
                            if !siteName.isEmpty, index < result.pieces.count {
                                Text(preview(result.pieces[index]))
                                    .font(.body.monospaced())
                                    .foregroundStyle(Color("AccentColor"))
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
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            }
            .padding(20)
            .padding(.bottom, 196)
          }

          VStack(spacing: 4) {
              PasswordPlate(result: result, report: report, blurSecret: store.settings.blurSecretCode) {
                  showReport = true
              }
          }
          .padding(.horizontal, 16)
          .padding(.top, 10)
          .padding(.bottom, 6)
          .background(.bar)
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
