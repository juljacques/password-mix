import XCTest
@testable import RecipeChef

final class RecipeEngineTests: XCTestCase {
    func testFacebookSampleRecipe() {
        let recipe = Recipe(name: "Sample", steps: [
            .find(FindStep(selector: .count, target: .vowel, source: .siteName)),
            .find(FindStep(selector: .firstThree, target: .vowel, source: .siteName, capitalize: true)),
            .find(FindStep(selector: .firstThree, target: .character, source: .siteName, shift: .advance)),
            .secret
        ])
        let cooked = RecipeEngine.cook(recipe: recipe, siteName: "facebook", secretCode: "f!s#")
        XCTAssertEqual(cooked.password, "4AEOgbd f!s#".replacingOccurrences(of: " ", with: ""))
    }

    func testSiteNameDropsExtensionAndWWW() {
        XCTAssertEqual(RecipeEngine.normalizeSiteName("https://www.Twitter.com/home"), "twitter")
    }

    func testAdvanceWrapsAndKeepsCase() {
        let step = FindStep(selector: .every, target: .character, source: .siteName, shift: .advance)
        XCTAssertEqual(RecipeEngine.apply(step, to: "aOz9", layout: .qwerty), "bPa0")
    }

    func testDecrementWraps() {
        let step = FindStep(selector: .every, target: .character, source: .siteName, shift: .decrement)
        XCTAssertEqual(RecipeEngine.apply(step, to: "bA0", layout: .qwerty), "aZ9")
    }

    func testAlphabetPositionSkipsSymbols() {
        let step = FindStep(selector: .every, target: .character, source: .generatedPassword, transform: .alphabetPosition)
        XCTAssertEqual(RecipeEngine.apply(step, to: "cX&m", layout: .qwerty), "32413")
    }

    func testSpecialCharacter() {
        let step = FindStep(selector: .every, target: .character, source: .siteName, transform: .specialCharacter)
        XCTAssertEqual(RecipeEngine.apply(step, to: "518", layout: .qwerty), "%!*")
    }

    func testKeyboardNeighborWrapsAndKeepsCase() {
        let step = FindStep(selector: .every, target: .character, source: .siteName, transform: .keyboardRight)
        XCTAssertEqual(RecipeEngine.apply(step, to: "dM7", layout: .qwerty), "fZ8")
    }

    func testReverseFirstThreeVowels() {
        let step = FindStep(selector: .firstThree, target: .vowel, source: .siteName, reverse: true, capitalize: true)
        XCTAssertEqual(RecipeEngine.apply(step, to: "facebook", layout: .qwerty), "OEA")
    }

    func testPopularSiteListHasOneHundredNames() {
        XCTAssertEqual(RecipeEngine.popularSites.count, 100)
        XCTAssertEqual(Set(RecipeEngine.popularSites).count, 100)
    }

    func testSiteHintsChooseWhatToType() {
        XCTAssertEqual(SiteNameHint.serviceName.siteInput(for: "Facebook"), "Facebook")
        XCTAssertEqual(SiteNameHint.firstFiveLetters.siteInput(for: "Facebook"), "faceb")
        XCTAssertEqual(SiteNameHint.serviceURL.siteInput(for: "Facebook"), "facebook.com")
        XCTAssertEqual(SiteNameHint.serviceURL.siteInput(for: "https://www.rbc.com/login"), "rbc.com")
    }

    func testSecretIsRequiredForApproval() {
        let recipe = Recipe(name: "Sample", steps: [.secret, .characters("Aa1!")])
        let report = RecipeEngine.report(recipe: recipe, siteName: "facebook", secretCode: "")
        XCTAssertFalse(report.approved)
    }
}
