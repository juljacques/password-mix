import Foundation
import SwiftUI
import UIKit

enum Appearance: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct AppSettings: Codable, Equatable {
    var requirePasscode: Bool = false
    var autoLockMinutes: Int = 0
    var selfDestructAttempts: Int = 0
    var blurSecretCode: Bool = true
    var keyboardLayout: KeyboardLayout = .qwerty
    var hasSeenIntro: Bool = false
    var appearance: Appearance = .system

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        requirePasscode = try container.decodeIfPresent(Bool.self, forKey: .requirePasscode) ?? false
        autoLockMinutes = try container.decodeIfPresent(Int.self, forKey: .autoLockMinutes) ?? 0
        selfDestructAttempts = try container.decodeIfPresent(Int.self, forKey: .selfDestructAttempts) ?? 0
        blurSecretCode = try container.decodeIfPresent(Bool.self, forKey: .blurSecretCode) ?? true
        keyboardLayout = try container.decodeIfPresent(KeyboardLayout.self, forKey: .keyboardLayout) ?? .qwerty
        hasSeenIntro = try container.decodeIfPresent(Bool.self, forKey: .hasSeenIntro) ?? false
        appearance = try container.decodeIfPresent(Appearance.self, forKey: .appearance) ?? .system
    }
}

private struct StoredLibrary: Codable {
    var recipes: [Recipe]
}

@MainActor
final class RecipeStore: ObservableObject {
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
        var saved = recipe
        saved.updatedAt = Date()
        if let index = recipes.firstIndex(where: { $0.id == saved.id }) {
            recipes[index] = saved
        } else {
            recipes.insert(saved, at: 0)
        }
        persistRecipes()
    }

    func delete(_ recipe: Recipe) {
        recipes.removeAll { $0.id == recipe.id }
        persistRecipes()
    }

    func deleteAllRecipes() {
        recipes = []
        persistRecipes()
    }

    func exportData() throws -> Data {
        try JSONEncoder.pretty.encode(recipes)
    }

    func importData(_ data: Data) throws {
        recipes = try decodeRecipes(data)
        persistRecipes()
    }

    private func load() {
        if let data = try? Data(contentsOf: recipesURL),
           let decoded = try? decodeRecipes(data) {
            recipes = decoded
            persistRecipes()
        }
        if let data = try? Data(contentsOf: settingsURL),
           let decoded = try? JSONDecoder.recipe.decode(AppSettings.self, from: data) {
            settings = decoded
        }
    }

    private func persistRecipes() {
        guard let data = try? JSONEncoder.pretty.encode(recipes) else { return }
        try? data.write(to: recipesURL, options: [.atomic])
    }

    private func decodeRecipes(_ data: Data) throws -> [Recipe] {
        if let recipes = try? JSONDecoder.recipe.decode([Recipe].self, from: data) {
            return recipes
        }
        return try JSONDecoder.recipe.decode(StoredLibrary.self, from: data).recipes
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
