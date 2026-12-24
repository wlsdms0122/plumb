//
//  StyleValidatorTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

@testable import Lint
import LintTestSupport
import Testing

@Suite("StyleValidator")
struct StyleValidatorTests {
    private struct Misnamed: Rule {
        static let description = RuleDescription(
            name: "Mis-named",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: Misnamed? = Misnamed()
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    /// Has a value whose key says whether a rule is enabled.
    private struct Reserved: Rule {
        static let description = RuleDescription(
            name: "reserved",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: Reserved? = Reserved(enabled: true)
        
        let enabled: Bool
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    private struct Ambiguous: Rule {
        static let description = RuleDescription(
            name: "ambiguous",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: Ambiguous? = Ambiguous(maxURL: 1, maxUrl: 2)
        
        let maxURL: Int
        let maxUrl: Int
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    /// Has no standard, so only its example tells the names of its values.
    private struct Unnamable: Rule {
        static let description = RuleDescription(
            name: "unnamable",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(configuration: "[rules.unnamable]\n_limit = 1")]
        )
        static let standard: Unnamable? = nil
        
        let _limit: Int
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    private struct ReservedWithoutStandard: Rule {
        static let description = RuleDescription(
            name: "reserved-without-standard",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(configuration: "[rules.reserved-without-standard]\nreason = \"a\"\nlimit = 1")]
        )
        static let standard: ReservedWithoutStandard? = nil
        
        let limit: Int
        let reason: String
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("What a configuration could not speak to is no style", arguments: [
        ([Misnamed.self], [], StyleError.invalidRuleName("Mis-named")),
        ([WordBan.self, WordBan.self], [], .duplicateRule("word-ban")),
        ([Reserved.self], [], .reservedKey(rule: "reserved", key: "enabled")),
        ([Ambiguous.self], [], .duplicateKey(rule: "ambiguous", key: "max_url")),
        ([Unnamable.self], [], .propertyWithoutKey(rule: "unnamable", property: "_limit")),
        ([ReservedWithoutStandard.self], [], .reservedKey(rule: "reserved-without-standard", key: "reason")),
        ([], [ToyLanguage(), ToyLanguage()], .duplicateExtension("toy"))
    ] as [([any Rule.Type], [any Language], StyleError)])
    func refuses(rules: [any Rule.Type], languages: [any Language], expected: StyleError) {
        // Given
        let style = Style(languages: languages, rules: rules)
        let sut = StyleValidator()
        
        // When
        let error = #expect(throws: StyleError.self) { try sut.validate(style) }
        
        // Then
        #expect(error == expected)
    }
    
    @Test("A setting is written as it is read, with a path from the folder of its configuration")
    func writesSettings() throws {
        // Given
        let style = Style(languages: [], rules: [FolderBan.self])
        let text = """
            [rules.folder-ban]
            folders = ["b \\"c\\"", ".", "./commit:1a"]
            names = { "a.b" = 1.0, c = -2.5 }
            """
        let tree = WorkingTree(files: [File(path: "a/plumb.toml", text: text), File(path: "a/b.txt", text: "")])
        
        // When
        let configurations = try ConfigurationTree(of: tree, style: style)
        let sut = try #require(configurations.setting(of: "folder-ban", at: .path("a/b.txt")))
        
        // Then
        #expect(sut.configuration == "a/plumb.toml")
        #expect(sut.setting.text(of: "folder-ban", in: "a") == text)
        #expect(try SettingForm(of: FolderBan.self).keys == ["folders", "names"])
        #expect(try SettingForm(of: WordBan.self).standard == ["word": "\"bad\""])
    }
    
    // MARK: - Public
    // MARK: - Private
}
