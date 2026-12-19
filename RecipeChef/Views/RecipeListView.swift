import SwiftUI

struct RecipeListView: View {
    @EnvironmentObject private var store: RecipeStore
    @State private var showOptions = false
    @State private var composing = false
    @State private var namingFolder = false
    @State private var folderName = ""

    var body: some View {
        NavigationStack {
            Group {
                if store.recipes.isEmpty && store.folders.isEmpty {
                    empty
                } else {
                    List {
                        if !store.folders.isEmpty {
                            Section("Folders") {
                                ForEach(store.folders) { folder in
                                    NavigationLink(value: folder) {
                                        Label(folder.name, systemImage: "folder")
                                    }
                                }
                                .onDelete { offsets in
                                    for index in offsets {
                                        store.deleteFolder(store.folders[index])
                                    }
                                }
                            }
                        }
                        let loose = store.recipes(in: nil)
                        if !loose.isEmpty {
                            Section(store.folders.isEmpty ? "Recipes" : "Not in a folder") {
                                ForEach(loose) { recipe in
                                    recipeRow(recipe)
                                }
                                .onDelete { offsets in
                                    for index in offsets {
                                        store.delete(loose[index])
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Recipes")
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeDetailView(recipeID: recipe.id)
            }
            .navigationDestination(for: RecipeFolder.self) { folder in
                FolderView(folderID: folder.id)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Options", systemImage: "slider.horizontal.3") {
                        showOptions = true
                    }
                    .accessibilityLabel("Options")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("New recipe", systemImage: "plus") { composing = true }
                        Button("New folder", systemImage: "folder.badge.plus") { namingFolder = true }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add")
                }
            }
            .sheet(isPresented: $showOptions) {
                OptionsView()
            }
            .navigationDestination(isPresented: $composing) {
                RecipeEditorView(recipe: nil)
            }
            .alert("New folder", isPresented: $namingFolder) {
                TextField("Folder name", text: $folderName)
                Button("Create") {
                    let name = folderName.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !name.isEmpty { _ = store.addFolder(named: name) }
                    folderName = ""
                }
                Button("Cancel", role: .cancel) { folderName = "" }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "text.book.closed")
                .font(.largeTitle)
                .foregroundStyle(Color("AccentColor"))
                .accessibilityHidden(true)
            Text("No recipes yet")
                .font(.title2.weight(.semibold))
            Text("A recipe turns any site name into a password you can rebuild. The password itself is never saved.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Button("Write a recipe") { composing = true }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

struct FolderView: View {
    @EnvironmentObject private var store: RecipeStore
    let folderID: UUID
    @State private var composing = false

    private var folder: RecipeFolder? {
        store.folders.first { $0.id == folderID }
    }

    var body: some View {
        let recipes = store.recipes(in: folderID)
        Group {
            if recipes.isEmpty {
                ContentUnavailableView("No recipes in this folder", systemImage: "folder", description: Text("Add a recipe for the accounts that belong here."))
            } else {
                List {
                    ForEach(recipes) { recipe in
                        recipeRow(recipe)
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            store.delete(recipes[index])
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle(folder?.name ?? "Folder")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New recipe", systemImage: "plus") { composing = true }
                    .accessibilityLabel("New recipe")
            }
        }
        .navigationDestination(isPresented: $composing) {
            RecipeEditorView(recipe: nil, folderID: folderID)
        }
    }
}

private func recipeRow(_ recipe: Recipe) -> some View {
    NavigationLink(value: recipe) {
        VStack(alignment: .leading, spacing: 4) {
            Text(recipe.name)
                .font(.headline)
            Text(recipe.steps.count == 1 ? "1 step" : "\(recipe.steps.count) steps")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
