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
                            Text("Each recipe rebuilds a password from the name. Passwords are not stored.")
                                .foregroundStyle(Theme.graphite)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .recipeScreen()
                }
            }
            .navigationTitle("Recipes")
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeDetailView(recipeID: recipe.id)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Options", systemImage: "slider.horizontal.3") {
                        showOptions = true
                    }
                    .accessibilityLabel("Options")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New recipe", systemImage: "plus") {
                        composing = true
                    }
                    .accessibilityLabel("New recipe")
                }
            }
            .sheet(isPresented: $showOptions) {
                OptionsView()
            }
            .navigationDestination(isPresented: $composing) {
                RecipeEditorView(recipe: nil)
            }
            .background(Theme.fog)
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text("Password Mix")
                .mixTitle()
            Text("Write one recipe. Use it to rebuild a different password for each name.")
                .font(.body)
                .foregroundStyle(Theme.graphite)
            Button("Write a recipe") { composing = true }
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
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "text.book.closed")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(recipe.name)
                    .font(.headline)
                Text(recipe.siteHint.title)
                    .font(.subheadline)
                    .foregroundStyle(Theme.graphite)
                if !recipe.sites.isEmpty {
                    Text(recipe.sites.joined(separator: "  ·  "))
                        .font(.subheadline)
                        .foregroundStyle(Theme.graphite)
                        .lineLimit(2)
                }
            }
            .padding(.vertical, 4)
        }
        .accessibilityElement(children: .combine)
    }
}
