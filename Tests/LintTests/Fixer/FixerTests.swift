//
//  FixerTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintTestSupport
import Testing

@Suite("Fixer")
struct FixerTests {
    /// Wants a file to have a text, and puts it where the file starts.
    private struct Opening {
        let text: String
        
        func findings(in file: File) -> [Finding] {
            guard file.text?.contains(text) == false else { return [] }
            
            let edit = TextEdit(path: file.path, range: 0 ..< 0, replacement: text)
            
            return [Finding(Location(file.path), "", fix: Fix([edit]))]
        }
    }
    
    private struct FirstOpening: Rule {
        static let description = RuleDescription(
            name: "first-opening",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: FirstOpening? = FirstOpening()
        
        func findings(in file: File) -> [Finding] {
            Opening(text: "first\n").findings(in: file)
        }
    }
    
    private struct SecondOpening: Rule {
        static let description = RuleDescription(
            name: "second-opening",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: SecondOpening? = SecondOpening()
        
        func findings(in file: File) -> [Finding] {
            Opening(text: "second\n").findings(in: file)
        }
    }
    
    /// Puts brackets around a file, one edit at each end.
    private struct Bracket: Rule {
        static let description = RuleDescription(
            name: "bracket",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: Bracket? = Bracket()
        
        func findings(in file: File) -> [Finding] {
            guard let text = file.text, !text.hasPrefix("[") else { return [] }
            
            let end = text.utf8.count
            
            return [Finding(Location(file.path), "", fix: Fix([
                TextEdit(path: file.path, range: end ..< end, replacement: "]"),
                TextEdit(path: file.path, range: 0 ..< 0, replacement: "[")
            ]))]
        }
    }
    
    /// Undoes what `WordBan` does.
    private struct WordWish: Rule {
        static let description = RuleDescription(
            name: "word-wish",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: WordWish? = WordWish()
        
        func findings(in file: File) -> [Finding] {
            guard file.text?.contains("bad") == false else { return [] }
            
            let edit = TextEdit(path: file.path, range: 0 ..< 0, replacement: "bad")
            
            return [Finding(Location(file.path), "", fix: Fix([edit]))]
        }
    }
    
    /// Wants a file to have a number of characters, and adds one at a time.
    private struct Length: Rule {
        static let description = RuleDescription(
            name: "length",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(configuration: "rules.length = { count = 1 }")]
        )
        static let standard: Length? = nil
        
        let count: Int
        
        func findings(in file: File) -> [Finding] {
            guard file.path == "a.txt", let text = file.text, text.count < count else { return [] }
            
            let edit = TextEdit(path: file.path, range: 0 ..< 0, replacement: "a")
            
            return [Finding(Location(file.path), "", fix: Fix([edit]))]
        }
    }
    
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Two fixes at one place end the same whichever rule comes first", arguments: [false, true])
    func settlesInOneWay(isReversed: Bool) throws {
        // Given
        let rules: [any Rule.Type] = [FirstOpening.self, SecondOpening.self]
        let sut = try fixer(isReversed ? rules.reversed() : rules)
        
        // When
        let fixed = try sut.fix(contents(["a.txt": "text"]))
        
        // Then
        #expect(fixed.files.map(\.text) == ["second\nfirst\ntext"])
    }
    
    @Test("Fixes that lie between the edits of another are written where they belong")
    func writesInterleaved() throws {
        // Given
        let sut = try fixer([Bracket.self, WordBan.self])
        
        // When
        let fixed = try sut.fix(contents(["a.txt": "a bad b\nc bad d"]))
        
        // Then
        #expect(fixed.files.map(\.text) == ["[a  b\nc  d]"])
    }
    
    @Test("Only the files at the paths are fixed")
    func fixesPathsAlone() throws {
        // Given
        let sut = try fixer([WordBan.self])
        
        // When
        let fixed = try sut.fix(contents(["a/a.txt": "bad", "b/b.txt": "bad"]), at: ["a"])
        
        // Then
        #expect(fixed.files == [File(path: "a/a.txt", text: "")])
        #expect(fixed.report.diagnostics.isEmpty)
    }
    
    @Test("Fixes that undo one another are refused by the rules of the last round, not run without end")
    func throwsWhenNeverSettled() throws {
        // Given
        let sut = try fixer([WordBan.self, WordWish.self])
        
        // When
        let error = #expect(throws: FixerError.self) { try sut.fix(contents(["a.txt": "bad"])) }
        
        // Then
        #expect(error?.description == "after 100 rounds there is still something to fix, by word-wish")
    }
    
    @Test("A hundred rounds are carried out, and what needs more is refused")
    func carriesOutHundredRounds() throws {
        // Given
        let sut = try fixer([Length.self])
        
        // When
        let fixed = try sut.fix(contents(["a.txt": "", "plumb.toml": "rules.length = { count = 100 }"]))
        let error = #expect(throws: FixerError.self) {
            try sut.fix(contents(["a.txt": "", "plumb.toml": "rules.length = { count = 101 }"]))
        }
        
        // Then
        #expect(fixed.files.map { $0.text?.count } == [100])
        #expect(error?.description == "after 100 rounds there is still something to fix, by length")
    }
    
    @Test("Of two fixes that touch, the one that comes first in the report is applied first")
    func followsReport() throws {
        // Given
        let sut = try fixer([WordBan.self, Bracket.self])
        
        // When
        let fixed = try sut.fix(contents(["a.txt": "bad"]))
        
        // Then
        #expect(fixed.files.map(\.text) == ["[]"])
    }
    
    @Test("A configuration is read again after a round, and a file that is ignored is not fixed")
    func readsConfigurationAgain() throws {
        // Given
        let sut = try fixer([WordBan.self])
        
        // When
        let fixed = try sut.fix(contents([
            "plumb.toml": """
                ignored = ["b.txt"] # bad

                [[exceptions]]
                rule = "word-ban"
                path = "c.txt"
                reason = "It is old."
                """,
            "a.txt": "bad",
            "b.txt": "bad",
            "c.txt": "bad"
        ]))
        
        // Then
        #expect(fixed.files.map(\.path) == ["a.txt", "plumb.toml"])
        #expect(fixed.report.ignored == 1)
        #expect(fixed.report.judgements.map(\.hidden) == [1])
        #expect(!fixed.report.hasErrors)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func fixer(_ rules: [any Rule.Type]) throws -> Fixer {
        Fixer(linter: try Linter(style: Style(languages: [], rules: rules)))
    }
    
    private func contents(_ files: [Path: String]) -> ContentSet {
        ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })])
    }
}
