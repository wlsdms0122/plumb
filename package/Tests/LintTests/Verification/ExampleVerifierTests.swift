//
//  ExampleVerifierTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintTestSupport
import Testing

@Suite("ExampleVerifier")
struct ExampleVerifierTests {
    /// Finds nothing, whatever its examples say.
    private struct Blind: Rule {
        static let description = RuleDescription(
            name: "blind",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(["a.txt": "bad"], findings: [Location("a.txt", line: 1)])]
        )
        static let standard: Blind? = Blind()
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    /// Has an example without a finding, and none with one.
    private struct Idle: Rule {
        static let description = RuleDescription(
            name: "idle",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(["a.txt": "a text is no source"])]
        )
        static let standard: Idle? = Idle()
        
        func findings(in subject: SourceFile) -> [Finding] { [] }
    }
    
    /// Has a fix that its examples do not show.
    private struct Silent: Rule {
        static let description = RuleDescription(
            name: "silent",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(["a.txt": "bad"], findings: [Location("a.txt", line: 1)]), Example(["a.txt": "good"])]
        )
        static let standard: Silent? = Silent()
        
        func findings(in subject: File) -> [Finding] {
            WordBan.standard?.findings(in: subject) ?? []
        }
    }
    
    /// Needs values and has an example without them.
    private struct Unset: Rule {
        static let description = RuleDescription(
            name: "unset",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [
                Example(
                    ["a.txt": "one"],
                    configuration: "rules.unset = { word = \"one\" }",
                    findings: [Location("a.txt", line: 1), Location("plumb.toml", line: 1)]
                ),
                Example(["a.txt": "one"])
            ]
        )
        static let standard: Unset? = nil
        
        let word: String
        
        func findings(in subject: File) -> [Finding] {
            subject.text?.contains(word) == true ? [Finding(Location(subject.path, line: 1), "")] : []
        }
    }
    
    /// Is a warning and has a fix.
    private struct Meddling: Rule {
        static let description = RuleDescription(
            name: "meddling",
            sentence: "",
            reason: "",
            severity: .warning,
            examples: [
                Example(["a.txt": "bad"], findings: [Location("a.txt", line: 1)], fixed: ["a.txt": ""]),
                Example(["a.txt": "good"])
            ]
        )
        static let standard: Meddling? = Meddling()
        
        func findings(in subject: File) -> [Finding] {
            WordBan.standard?.findings(in: subject) ?? []
        }
    }
    
    /// Has a fix that takes several rounds, each of which leaves one finding.
    private struct Slow: Rule {
        static let description = RuleDescription(
            name: "slow",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [
                Example(["a.txt": "a"], findings: [Location("a.txt")], fixed: ["a.txt": "aaaa"]),
                Example(["a.txt": "aaaa"])
            ]
        )
        static let standard: Slow? = Slow()
        
        func findings(in subject: File) -> [Finding] {
            guard let text = subject.text, text.count < 4 else { return [] }
            
            let edit = TextEdit(path: subject.path, range: 0 ..< 0, replacement: "a")
            
            return [Finding(Location(subject.path), "", fix: Fix([edit]))]
        }
    }
    
    /// Has a fix that leaves what it was for.
    private struct Growing: Rule {
        static let description = RuleDescription(
            name: "growing",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [
                Example(["a.txt": "a"], findings: [Location("a.txt")], fixed: ["a.txt": "aa"]),
                Example(["a.txt": ""])
            ]
        )
        static let standard: Growing? = Growing()
        
        func findings(in subject: File) -> [Finding] {
            guard subject.text?.isEmpty == false else { return [] }
            
            let edit = TextEdit(path: subject.path, range: 0 ..< 0, replacement: "a")
            
            return [Finding(Location(subject.path), "", fix: Fix([edit]))]
        }
    }
    
    /// Has an example with a file that is not read.
    private struct Unreadable: Rule {
        static let description = RuleDescription(
            name: "unreadable",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(["a.txt": ""]), Example(configuration: "ruels = {}", findings: [Location("a.txt")])]
        )
        static let standard: Unreadable? = Unreadable()
        
        func findings(in subject: Commit) -> [Finding] { [] }
    }
    
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Rules whose examples hold have no failures, whatever content they are on")
    func passesHoldingExamples() throws {
        // Given
        let rules: [any Rule.Type] = [WordBan.self, CommitTitle.self, FolderBan.self, Slow.self]
        let sut = try ExampleVerifier(style: Style(languages: [], rules: rules))
        
        // When
        let failures = sut.failures()
        
        // Then
        #expect(failures.isEmpty)
    }
    
    @Test("A rule that disagrees with its examples, or lacks one of the two kinds, fails")
    func failsOthers() throws {
        // Given
        let rules: [any Rule.Type] = [
            Blind.self, Idle.self, Silent.self, Unset.self, Growing.self, Unreadable.self, Meddling.self
        ]
        let sut = try ExampleVerifier(style: Style(languages: [ToyLanguage()], rules: rules))
        
        // When
        let failures = sut.failures().map(\.description)
        
        // Then
        #expect(failures == [
            "blind: no example is without one",
            "blind, example 1: found nothing, expected a.txt:1",
            "idle: no example has a finding",
            "idle, example 1: it shows the rule nothing to judge",
            "silent, example 1: a finding has a fix, and the example does not show it",
            "unset, example 2: it shows the rule nothing to judge",
            "growing, example 1: after 100 rounds there is still something to fix, by growing",
            "unreadable, example 1: commit: is unread: the repository was given no CommitLog",
            "unreadable, example 1: it shows the rule nothing to judge",
            "unreadable, example 2: plumb.toml: there is no key `ruels`",
            "meddling, example 1: a finding has a fix, and a warning leaves it open whether anything is wrong"
        ])
    }
    
    // MARK: - Public
    // MARK: - Private
}
