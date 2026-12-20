import SwiftUI

struct RecipeListView: View {
    @EnvironmentObject private var store: RecipeStore
    @State private var showOptions = false
    @State private var composing = false

    var body: some View {
        NavigationStack {
            Group {
                if store.recipes.isEmpty {
                    empty
                } else {
                    List {
                        Section {
                            ForEach(store.recipes) { recipe in
                                NavigationLink(value: recipe) {
                                    RecipeRow(recipe: recipe)
                                }
                                .listRowBackground(Theme.paper)
                                .listRowSeparatorTint(Theme.mist)
                            }
                            .onDelete { offsets in
                                for index in offsets {
                                    store.delete(store.recipes[index])
                                }
                            }
                        } footer: {
                            Text("Each set of mixing rules rebuilds a password from the site. Passwords are not stored.")
                                .foregroundStyle(Theme.graphite)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .recipeScreen()
                }
            }
            .navigationTitle("Mixing rules")
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeDetailView(recipeID: recipe.id)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {
                        showOptions = true
                    }
                    .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New mixing rules", systemImage: "plus") {
                        composing = true
                    }
                    .accessibilityLabel("New mixing rules")
                }
            }
            .sheet(isPresented: $showOptions) {
                OptionsView()
            }
            .navigationDestination(isPresented: $composing) {
                RecipeEditorView(recipe: nil)
            }
            .background(Theme.paper)
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text("Password Mix")
                .mixTitle()
            Text("Write mixing rules once. Use them to rebuild a different password for each site.")
                .font(.body)
                .foregroundStyle(Theme.graphite)
            Button("Write mixing rules") { composing = true }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .recipeScreen()
    }
}

struct RecipeRow: View {
    let recipe: Recipe

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(recipe.name)
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Text("Last saved \(recipe.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                .font(.subheadline)
                .foregroundStyle(Theme.pewter)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
