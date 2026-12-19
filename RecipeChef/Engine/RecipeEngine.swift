import Foundation

enum KeyboardLayout: String, Codable, CaseIterable, Identifiable {
    case qwerty, qwertz, azerty
    var id: String { rawValue }

    var title: String {
        switch self {
        case .qwerty: return "QWERTY"
        case .qwertz: return "QWERTZ"
        case .azerty: return "AZERTY"
        }
    }

    var rows: [String] {
        switch self {
        case .qwerty:
            return ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm"]
        case .qwertz:
            return ["1234567890", "qwertzuiop", "asdfghjkl", "yxcvbnm"]
        case .azerty:
            return ["1234567890", "azertyuiop", "qsdfghjklm", "wxcvbn"]
        }
    }
}

struct PasswordPiece: Equatable {
    var text: String
    var isSecret: Bool
    var stepIndex: Int
}

struct CookResult: Equatable {
    var password: String
    var pieces: [PasswordPiece]
    var needsSecret: Bool
    var secretMissing: Bool
}

struct SiteCheck: Equatable {
    var hasLowercase: Bool
    var hasUppercase: Bool
    var hasNumber: Bool
    var hasSpecial: Bool
    var longEnough: Bool

    var score: Int {
        var value = 0
        if longEnough { value += 1 }
        if hasNumber { value += 1 }
        if hasSpecial { value += 1 }
        if hasLowercase && hasUppercase { value += 1 }
        return value
    }

    var passed: Bool { score == 4 }
}

struct RecipeReport: Equatable {
    var current: SiteCheck
    var average: Double
    var approved: Bool
    var tested: Int
}

enum RecipeEngine {
    static let vowels = Set("aeiou")

    static func normalizeSiteName(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let range = value.range(of: "://") {
            value = String(value[range.upperBound...])
        }
        if value.hasPrefix("www.") {
            value.removeFirst(4)
        }
        if let slash = value.firstIndex(of: "/") {
            value = String(value[..<slash])
        }
        if let dot = value.firstIndex(of: ".") {
            value = String(value[..<dot])
        }
        return String(value.filter { $0.isLetter || $0.isNumber })
    }

    static func cook(
        recipe: Recipe,
        siteName: String,
        secretCode: String,
        layout: KeyboardLayout = .qwerty
    ) -> CookResult {
        let site = normalizeSiteName(siteName)
        var password = ""
        var pieces: [PasswordPiece] = []
        let needsSecret = recipe.usesSecretCode
        let secretMissing = needsSecret && secretCode.isEmpty

        for (index, step) in recipe.steps.enumerated() {
            let piece: String
            let secret: Bool
            switch step {
            case .secret:
                piece = secretCode
                secret = true
            case .characters(let text):
                piece = text
                secret = false
            case .find(let find):
                let source = find.source == .siteName ? site : password
                piece = apply(find, to: source, layout: layout)
                secret = false
            }
            pieces.append(PasswordPiece(text: piece, isSecret: secret, stepIndex: index))
            password += piece
        }

        return CookResult(
            password: password,
            pieces: pieces,
            needsSecret: needsSecret,
            secretMissing: secretMissing
        )
    }

    static func check(_ password: String) -> SiteCheck {
        SiteCheck(
            hasLowercase: password.contains { $0.isLowercase && $0.isLetter },
            hasUppercase: password.contains { $0.isUppercase && $0.isLetter },
            hasNumber: password.contains { $0.isNumber },
            hasSpecial: password.contains { !$0.isLetter && !$0.isNumber },
            longEnough: password.count >= 8
        )
    }

    static func report(
        recipe: Recipe,
        siteName: String,
        secretCode: String,
        layout: KeyboardLayout = .qwerty
    ) -> RecipeReport {
        let currentPassword = cook(recipe: recipe, siteName: siteName, secretCode: secretCode, layout: layout).password
        let current = check(currentPassword)
        let scores = popularSites.map { site in
            check(cook(recipe: recipe, siteName: site, secretCode: secretCode, layout: layout).password).score
        }
        let average = scores.isEmpty ? 0 : Double(scores.reduce(0, +)) / Double(scores.count)
        let approved = !recipe.steps.isEmpty
            && !(recipe.usesSecretCode && secretCode.isEmpty)
            && scores.allSatisfy { $0 == 4 }
        return RecipeReport(current: current, average: average, approved: approved, tested: scores.count)
    }

    static func strengthLabel(for check: SiteCheck, secretMissing: Bool) -> String {
        if secretMissing { return "Enter secret code" }
        switch check.score {
        case 4: return "Strong"
        case 3: return "Good"
        case 2: return "Kinda weak"
        default: return "Very weak"
        }
    }

    static func apply(_ step: FindStep, to source: String, layout: KeyboardLayout) -> String {
        var extracted = extract(step, from: source)
        if step.reverse, extracted.count > 1 {
            extracted = String(extracted.reversed())
        }
        if step.shift != .none {
            extracted = String(extracted.compactMap { shift($0, step.shift) })
        }
        switch step.transform {
        case .none:
            break
        case .alphabetPosition:
            extracted = extracted.compactMap(alphabetPosition).joined()
        case .keyboardLeft:
            extracted = String(extracted.compactMap { keyboardNeighbor($0, direction: -1, layout: layout) })
        case .keyboardRight:
            extracted = String(extracted.compactMap { keyboardNeighbor($0, direction: 1, layout: layout) })
        case .specialCharacter:
            extracted = String(extracted.compactMap(specialCharacter))
        }
        if step.capitalize {
            extracted = extracted.uppercased()
        }
        return extracted
    }

    private static func extract(_ step: FindStep, from source: String) -> String {
        let pool: [Character]
        switch step.target {
        case .character:
            pool = source.filter { $0.isLetter || $0.isNumber }
        case .vowel:
            pool = source.filter { vowels.contains($0.lowercased()) && $0.isLetter }
        case .consonant:
            pool = source.filter { $0.isLetter && !vowels.contains($0.lowercased()) }
        }

        if step.selector == .count {
            return String(pool.count)
        }

        let chosen: [Character]
        switch step.selector {
        case .every:
            chosen = pool
        case .first:
            chosen = Array(pool.prefix(1))
        case .second:
            chosen = pool.count >= 2 ? [pool[1]] : []
        case .third:
            chosen = pool.count >= 3 ? [pool[2]] : []
        case .last:
            chosen = Array(pool.suffix(1))
        case .firstTwo:
            chosen = Array(pool.prefix(2))
        case .firstThree:
            chosen = Array(pool.prefix(3))
        case .lastTwo:
            chosen = Array(pool.suffix(2))
        case .lastThree:
            chosen = Array(pool.suffix(3))
        case .count:
            chosen = []
        }
        return String(chosen)
    }

    private static func shift(_ character: Character, _ shift: FindStep.Shift) -> Character? {
        let delta = shift == .advance ? 1 : -1
        if character.isNumber, let value = character.wholeNumberValue {
            let next = (value + delta + 10) % 10
            return Character(String(next))
        }
        guard let scalar = character.unicodeScalars.first, character.isLetter else { return nil }
        let lower = Character(String(character).lowercased())
        guard let ascii = lower.asciiValue, ascii >= 97, ascii <= 122 else { return nil }
        let offset = Int(ascii - 97)
        let next = (offset + delta + 26) % 26
        let shifted = Character(UnicodeScalar(97 + next)!)
        if character.isUppercase {
            return Character(String(shifted).uppercased())
        }
        _ = scalar
        return shifted
    }

    private static func alphabetPosition(_ character: Character) -> String? {
        guard character.isLetter else { return nil }
        let lower = Character(String(character).lowercased())
        guard let ascii = lower.asciiValue, ascii >= 97, ascii <= 122 else { return nil }
        return String(Int(ascii - 96))
    }

    private static func specialCharacter(_ character: Character) -> Character? {
        let map: [Character: Character] = [
            "1": "!", "2": "@", "3": "#", "4": "$", "5": "%",
            "6": "^", "7": "&", "8": "*", "9": "(", "0": ")"
        ]
        return map[character]
    }

    private static func keyboardNeighbor(_ character: Character, direction: Int, layout: KeyboardLayout) -> Character? {
        guard character.isLetter || character.isNumber else { return nil }
        let lowered = Character(String(character).lowercased())
        for row in layout.rows {
            let keys = Array(row)
            guard let index = keys.firstIndex(of: lowered) else { continue }
            let next = (index + direction + keys.count) % keys.count
            let neighbor = keys[next]
            if character.isUppercase, neighbor.isLetter {
                return Character(String(neighbor).uppercased())
            }
            return neighbor
        }
        return nil
    }

    static let popularSites: [String] = [
        "google", "youtube", "facebook", "instagram", "twitter", "wikipedia", "amazon", "yahoo",
        "reddit", "netflix", "whatsapp", "linkedin", "tiktok", "bing", "ebay", "pinterest",
        "paypal", "apple", "microsoft", "github", "spotify", "twitch", "dropbox", "adobe",
        "wordpress", "tumblr", "imgur", "cnn", "bbc", "nytimes", "espn", "craigslist",
        "walmart", "target", "bestbuy", "etsy", "airbnb", "uber", "lyft", "booking",
        "expedia", "tripadvisor", "yelp", "zillow", "indeed", "glassdoor", "salesforce",
        "slack", "zoom", "notion", "figma", "canva", "shopify", "stripe", "square",
        "chase", "wellsfargo", "bankofamerica", "citibank", "capitalone", "americanexpress",
        "discover", "venmo", "cashapp", "robinhood", "coinbase", "fidelity", "vanguard",
        "icloud", "outlook", "gmail", "proton", "duckduckgo", "quora", "medium", "substack",
        "discord", "telegram", "signal", "skype", "snapchat", "hulu", "disney", "hbomax",
        "peacock", "paramount", "soundcloud", "pandora", "vimeo", "dailymotion", "imdb",
        "rottentomatoes", "goodreads", "duolingo", "coursera", "udemy", "khanacademy",
        "weather", "accuweather", "nih"
    ]
}
