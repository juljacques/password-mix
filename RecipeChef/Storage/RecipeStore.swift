import Foundation

struct AppSettings: Codable, Equatable {
    var requirePasscode: Bool = false
    var autoLockMinutes: Int = 0
    var selfDestructAttempts: Int = 0
    var blurSecretCode: Bool = true
    var keyboardLayout: KeyboardLayout = .qwerty
    var hasSeenIntro: Bool = false
}

struct RecipeLibrary: Codable {
    var folders: [RecipeFolder]
    var recipes: [Recipe]
}

@MainActor
final class RecipeStore: ObservableObject {
    @Published private(set) var folders: [RecipeFolder] = []
    @Published private(set) var recipes: [Recipe] = []
    @Published var settings: AppSettings = AppSettings() {
        didSet { persistSettings() }
    }

    private let recipesURL: URL
    private let settingsURL: URL

    init(directory: URL? = nil) {
        let folder = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("RecipeChef", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        recipesURL = folder.appendingPathComponent("recipes.json")
        settingsURL = folder.appendingPathComponent("settings.json")
        load()
    }

    func upsert(_ recipe: Recipe) {
        if let index = recipes.firstIndex(where: { $0.id == recipe.id }) {
            recipes[index] = recipe
        } else {
            recipes.insert(recipe, at: 0)
        }
        persistRecipes()
    }

    func delete(_ recipe: Recipe) {
        recipes.removeAll { $0.id == recipe.id }
        persistRecipes()
    }

    func deleteAllRecipes() {
        recipes = []
        folders = []
        persistRecipes()
    }

    func addFolder(named name: String) -> RecipeFolder {
        let folder = RecipeFolder(name: name)
        folders.append(folder)
        persistRecipes()
        return folder
    }

    func deleteFolder(_ folder: RecipeFolder) {
        folders.removeAll { $0.id == folder.id }
        for index in recipes.indices where recipes[index].folderID == folder.id {
            recipes[index].folderID = nil
        }
        persistRecipes()
    }

    func recipes(in folderID: UUID?) -> [Recipe] {
        recipes.filter { $0.folderID == folderID }
    }

    func exportData() throws -> Data {
        try JSONEncoder.pretty.encode(RecipeLibrary(folders: folders, recipes: recipes))
    }

    func importData(_ data: Data) throws {
        if let library = try? JSONDecoder.recipe.decode(RecipeLibrary.self, from: data) {
            folders = library.folders
            recipes = library.recipes
        } else {
            recipes = try JSONDecoder.recipe.decode([Recipe].self, from: data)
            folders = []
        }
        persistRecipes()
    }

    private func load() {
        if let data = try? Data(contentsOf: recipesURL) {
            if let library = try? JSONDecoder.recipe.decode(RecipeLibrary.self, from: data) {
                folders = library.folders
                recipes = library.recipes
            } else if let decoded = try? JSONDecoder.recipe.decode([Recipe].self, from: data) {
                recipes = decoded
            }
        }
        if let data = try? Data(contentsOf: settingsURL),
           let decoded = try? JSONDecoder.recipe.decode(AppSettings.self, from: data) {
            settings = decoded
        }
    }

    private func persistRecipes() {
        guard let data = try? JSONEncoder.pretty.encode(RecipeLibrary(folders: folders, recipes: recipes)) else { return }
        try? data.write(to: recipesURL, options: [.atomic])
    }

    private func persistSettings() {
        guard let data = try? JSONEncoder.pretty.encode(settings) else { return }
        try? data.write(to: settingsURL, options: [.atomic])
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

extension JSONDecoder {
    static var recipe: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
