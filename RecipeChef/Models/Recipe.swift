import Foundation

struct RecipeFolder: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

struct Recipe: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String
    var note: String
    var steps: [RecipeStep]
    var createdAt: Date
    var folderID: UUID?

    init(
        id: UUID = UUID(),
        name: String,
        note: String = "",
        steps: [RecipeStep],
        createdAt: Date = Date(),
        folderID: UUID? = nil
    ) {
        self.id = id
        self.name = name
        self.note = note
        self.steps = steps
        self.createdAt = createdAt
        self.folderID = folderID
    }

    var usesSecretCode: Bool {
        steps.contains { if case .secret = $0 { return true }; return false }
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
            case .siteName: return "site name"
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
