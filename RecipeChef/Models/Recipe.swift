import Foundation

enum SiteNameHint: String, Codable, CaseIterable, Identifiable {
    case serviceName
    case serviceURL
    case firstFiveLetters
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .serviceName: return "The name"
        case .serviceURL: return "The address"
        case .firstFiveLetters: return "First 5 letters"
        case .custom: return "Custom hint"
        }
    }

    var prompt: String {
        switch self {
        case .serviceName: return "Type the name, such as facebook or rbc."
        case .serviceURL: return "Type the address, such as facebook.com."
        case .firstFiveLetters: return "Type the first 5 letters of the name."
        case .custom: return "Use the hint saved with these mixing rules."
        }
    }

    func siteInput(for service: String) -> String {
        let trimmed = service.trimmingCharacters(in: .whitespacesAndNewlines)
        switch self {
        case .serviceName, .custom:
            return trimmed
        case .serviceURL:
            let host = trimmed.lowercased()
                .replacingOccurrences(of: "https://", with: "")
                .replacingOccurrences(of: "http://", with: "")
                .replacingOccurrences(of: "www.", with: "")
            let hostOnly = host.split(separator: "/").first.map(String.init) ?? host
            if hostOnly.contains(".") { return hostOnly }
            let slug = hostOnly.filter { $0.isLetter || $0.isNumber }
            return slug.isEmpty ? trimmed : slug + ".com"
        case .firstFiveLetters:
            let letters = trimmed.filter { $0.isLetter || $0.isNumber }
            return String(letters.prefix(5)).lowercased()
        }
    }
}

struct Recipe: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String
    var note: String
    var steps: [RecipeStep]
    var createdAt: Date
    var updatedAt: Date
    var sites: [String]
    var siteHint: SiteNameHint
    var customSiteHint: String
    var secretHint: String

    init(
        id: UUID = UUID(),
        name: String,
        note: String = "",
        steps: [RecipeStep],
        createdAt: Date = Date(),
        updatedAt: Date? = nil,
        sites: [String] = [],
        siteHint: SiteNameHint = .serviceName,
        customSiteHint: String = "",
        secretHint: String = ""
    ) {
        self.id = id
        self.name = name
        self.note = note
        self.steps = steps
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.sites = sites
        self.siteHint = siteHint
        self.customSiteHint = customSiteHint
        self.secretHint = secretHint
    }

    var usesSecretCode: Bool {
        steps.contains { if case .secret = $0 { return true }; return false }
    }

    var hintText: String {
        if siteHint == .custom {
            let custom = customSiteHint.trimmingCharacters(in: .whitespacesAndNewlines)
            return custom.isEmpty ? siteHint.prompt : custom
        }
        return siteHint.prompt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
        steps = try container.decode([RecipeStep].self, forKey: .steps)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? createdAt
        sites = try container.decodeIfPresent([String].self, forKey: .sites) ?? []
        siteHint = try container.decodeIfPresent(SiteNameHint.self, forKey: .siteHint) ?? .serviceName
        customSiteHint = try container.decodeIfPresent(String.self, forKey: .customSiteHint) ?? ""
        secretHint = try container.decodeIfPresent(String.self, forKey: .secretHint) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(note, forKey: .note)
        try container.encode(steps, forKey: .steps)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(sites, forKey: .sites)
        try container.encode(siteHint, forKey: .siteHint)
        try container.encode(customSiteHint, forKey: .customSiteHint)
        try container.encode(secretHint, forKey: .secretHint)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, note, steps, createdAt, updatedAt, sites, siteHint, customSiteHint, secretHint
    }
}

enum RecipeStep: Codable, Equatable, Hashable {
    case find(FindStep)
    case secret
    case characters(String)

    var sentence: String {
        switch self {
        case .find(let step):
            return step.sentence
        case .secret:
            return "Enter your secret code."
        case .characters(let text):
            return "Enter “\(text)”."
        }
    }
}

struct FindStep: Codable, Equatable, Hashable {
    var selector: Selector
    var target: Target
    var source: Source
    var reverse: Bool = false
    var shift: Shift = .none
    var transform: Transform = .none
    var capitalize: Bool = false

    enum Selector: String, Codable, CaseIterable, Identifiable {
        case first, second, third, last
        case firstTwo, firstThree, lastTwo, lastThree
        case every, count

        var id: String { rawValue }

        var isPlural: Bool {
            switch self {
            case .first, .second, .third, .last, .count: return false
            case .firstTwo, .firstThree, .lastTwo, .lastThree, .every: return true
            }
        }

        var take: Int? {
            switch self {
            case .first, .last, .second, .third: return 1
            case .firstTwo, .lastTwo: return 2
            case .firstThree, .lastThree: return 3
            case .every, .count: return nil
            }
        }
    }

    enum Target: String, Codable, CaseIterable, Identifiable {
        case vowel, consonant, character
        var id: String { rawValue }
    }

    enum Source: String, Codable, CaseIterable, Identifiable {
        case siteName, generatedPassword
        var id: String { rawValue }

        var label: String {
            switch self {
            case .siteName: return "name"
            case .generatedPassword: return "generated password"
            }
        }
    }

    enum Shift: String, Codable, CaseIterable, Identifiable {
        case none, advance, decrement
        var id: String { rawValue }
    }

    enum Transform: String, Codable, CaseIterable, Identifiable {
        case none, alphabetPosition, keyboardLeft, keyboardRight, specialCharacter
        var id: String { rawValue }
    }

    var expectsMultiple: Bool { selector.isPlural }

    var producesNumber: Bool { selector == .count }

    var sentence: String {
        var parts: [String] = []
        switch selector {
        case .count:
            parts.append("Find the number of \(target.plural) in the \(source.label)")
        case .every:
            parts.append("Find the \(target.plural) in the \(source.label)")
        case .first:
            parts.append("Find the first \(target.singular) in the \(source.label)")
        case .second:
            parts.append("Find the second \(target.singular) in the \(source.label)")
        case .third:
            parts.append("Find the third \(target.singular) in the \(source.label)")
        case .last:
            parts.append("Find the last \(target.singular) in the \(source.label)")
        case .firstTwo:
            parts.append("Find the first two \(target.plural) in the \(source.label)")
        case .firstThree:
            parts.append("Find the first three \(target.plural) in the \(source.label)")
        case .lastTwo:
            parts.append("Find the last two \(target.plural) in the \(source.label)")
        case .lastThree:
            parts.append("Find the last three \(target.plural) in the \(source.label)")
        }

        if reverse { parts.append("reverse it") }
        switch shift {
        case .none: break
        case .advance: parts.append("advance it")
        case .decrement: parts.append("decrement it")
        }
        switch transform {
        case .none: break
        case .alphabetPosition: parts.append("get its alphabet position")
        case .keyboardLeft: parts.append("get its keyboard neighbor to the left")
        case .keyboardRight: parts.append("get its keyboard neighbor to the right")
        case .specialCharacter: parts.append("enter its special character")
        }
        if capitalize { parts.append("capitalize") }
        parts.append(expectsMultiple || producesNumber ? "and enter them." : "and enter it.")
        return parts.joined(separator: ", ")
            .replacingOccurrences(of: ", and enter", with: ", and enter")
    }
}

extension FindStep.Target {
    var singular: String {
        switch self {
        case .vowel: return "vowel"
        case .consonant: return "consonant"
        case .character: return "character"
        }
    }

    var plural: String { singular + "s" }
}
