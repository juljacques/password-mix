import SwiftUI

struct RecipeEditorView: View {
    @EnvironmentObject private var store: RecipeStore
    @Environment(\.dismiss) private var dismiss

    let recipe: Recipe?

    @State private var name = ""
    @State private var note = ""
    @State private var sites: [String] = []
    @State private var newSite = ""
    @State private var siteHint: SiteNameHint = .serviceName
    @State private var customSiteHint = ""
    @State private var secretHint = ""
    @State private var steps: [RecipeStep] = []
    @State private var siteName = "facebook"
    @State private var secretCode = ""
    @State private var showBuilder = false
    @State private var showReport = false
    @State private var showName = false

    private var draft: Recipe {
        Recipe(
            id: recipe?.id ?? UUID(),
            name: name,
            note: note,
            steps: steps,
            createdAt: recipe?.createdAt ?? Date(),
            sites: sites,
            siteHint: siteHint,
            customSiteHint: customSiteHint,
            secretHint: secretHint
        )
    }

    private var result: CookResult {
        RecipeEngine.cook(recipe: draft, siteName: siteName, secretCode: secretCode, layout: store.settings.keyboardLayout)
    }

    private var report: RecipeReport {
        RecipeEngine.report(recipe: draft, siteName: siteName, secretCode: secretCode, layout: store.settings.keyboardLayout)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                fields
                stepsCard
                Button {
                    showBuilder = true
                } label: {
                    Label("Add step", systemImage: "plus")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.ember)

                TextField("Note", text: $note, axis: .vertical)
                    .font(.body)
                    .accessibilityLabel("Note")

                memoryCard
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
            .background(Theme.paper)
        }
        .recipeScreen()
        .navigationTitle(recipe == nil ? "New mixing rules" : (name.isEmpty ? "Mixing rules" : name))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { showName = true }
                    .disabled(steps.isEmpty)
            }
        }
        .sheet(isPresented: $showBuilder) {
            StepBuilderView { steps.append($0) }
        }
        .sheet(isPresented: $showReport) {
            StrengthReportView(siteName: siteName, report: report, secretMissing: result.secretMissing)
        }
        .alert("Name these mixing rules", isPresented: $showName) {
            TextField("Everyday accounts", text: $name)
            Button("Save") { save() }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The secret code is not saved. You will type it again when you use these mixing rules.")
        }
        .onAppear(perform: load)
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("facebook", text: $siteName)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(nil)
                    .font(.title3)
                    .accessibilityLabel("Name")
                Button {
                    siteName = RecipeEngine.popularSites.randomElement() ?? "facebook"
                } label: {
                    Image(systemName: "shuffle")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Try another name")
            }
            SecureToggleField(title: "Secret code", text: $secretCode, blurred: store.settings.blurSecretCode)
            if draft.usesSecretCode {
                TextField("Secret code hint", text: $secretHint)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityLabel("Secret code hint")
                Text("The hint is saved with these mixing rules. Do not type the secret code here.")
                    .font(.footnote)
                    .foregroundStyle(Theme.graphite)
            }
            Text(draft.hintText)
                .font(.body)
                .foregroundStyle(Theme.graphite)
            Text("The secret code is used now and never stored.")
                .font(.footnote)
                .foregroundStyle(Theme.graphite)
        }
    }

    private var memoryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sites")
                .noteHeading()
            Text("Sites that use these mixing rules.")
                .font(.body)
                .foregroundStyle(Theme.graphite)
            Text("Hint")
                .noteHeading()
            Picker("Hint", selection: $siteHint) {
                ForEach(SiteNameHint.allCases) { hint in
                    Text(hint.title).tag(hint)
                }
            }
            .labelsHidden()
            if siteHint == .custom {
                TextField("Your hint, such as first 5 letters", text: $customSiteHint)
            }
            ForEach(Array(sites.enumerated()), id: \.offset) { index, site in
                HStack {
                    Text(site)
                    Spacer()
                    Button(role: .destructive) {
                        sites.remove(at: index)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Remove \(site)")
                }
            }
            HStack {
                TextField("RBC, Facebook, Google", text: $newSite)
                    .textInputAutocapitalization(.words)
                    .accessibilityLabel("Name to remember")
                Button("Add") { addSite() }
                    .disabled(newSite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func addSite() {
        let site = newSite.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !site.isEmpty else { return }
        if !sites.contains(where: { $0.caseInsensitiveCompare(site) == .orderedSame }) {
            sites.append(site)
        }
        newSite = ""
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if steps.isEmpty {
                Text("Add a step. The sentence is the instruction you will follow later.")
                    .font(.body)
                    .foregroundStyle(Theme.graphite)
            }
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 20, alignment: .leading)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.sentence)
                            .font(.body)
                        if index < result.pieces.count, !result.pieces[index].text.isEmpty {
                            Text(piecePreview(result.pieces[index]))
                                .font(.body.monospaced())
                                .foregroundStyle(Theme.ink)
                        }
                    }
                    Spacer(minLength: 8)
                    Button(role: .destructive) {
                        steps.remove(at: index)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Delete step \(index + 1)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func piecePreview(_ piece: PasswordPiece) -> String {
        if piece.isSecret && store.settings.blurSecretCode {
            return String(repeating: "•", count: piece.text.count)
        }
        return piece.text
    }

    private func load() {
        guard let recipe else { return }
        name = recipe.name
        note = recipe.note
        sites = recipe.sites
        siteHint = recipe.siteHint
        customSiteHint = recipe.customSiteHint
        secretHint = recipe.secretHint
        steps = recipe.steps
    }

    private func save() {
        var saved = draft
        saved.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        store.upsert(saved)
        dismiss()
    }
}

struct SecureToggleField: View {
    let title: String
    @Binding var text: String
    var blurred: Bool
    @State private var revealed = false

    var body: some View {
        HStack {
            ZStack(alignment: .leading) {
                TextField(title, text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.none)
                    .keyboardType(.asciiCapable)
                    .foregroundStyle(blurred && !revealed ? Color.clear : Color.primary)
                    .accessibilityLabel(title)
                    .accessibilityValue(blurred && !revealed ? "Hidden" : text)
                if blurred && !revealed && !text.isEmpty {
                    Text(String(repeating: "•", count: text.count))
                        .accessibilityHidden(true)
                }
            }
            if blurred {
                Button(revealed ? "Hide" : "Show") { revealed.toggle() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .frame(minWidth: 52, minHeight: 44)
            }
        }
    }
}
