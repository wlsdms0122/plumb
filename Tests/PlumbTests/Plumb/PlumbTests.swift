//
//  PlumbTests.swift
//  PlumbTests
//
//  Created by JSilver on 12/26/26.
//

import Foundation
import JSilverStyle
import Lint
import LintProcess
import LintTestSupport
import Testing

@Suite("plumb", .timeLimit(.minutes(1)))
struct PlumbTests {
    // MARK: - Property
    private let sut = BuiltProduct("plumb").location
    private let jsilver = ["--plugin", BuiltProduct("plumb-jsilver").location.path(percentEncoded: false)]
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("It has no rule of its own")
    func hasNoRule() throws {
        // Given
        let repository = try repository()
        
        // When
        let results = try [["check"], ["rule"]].map { try run(sut, $0, in: repository) }
        
        // Then
        #expect(results.map(\.output) == ["0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 0 ignored, 0 rules\n", ""])
    }
    
    @Test("Handed the style of JSilver, it judges by each of its rules")
    func judgesByPlugin() throws {
        // Given
        let repository = try repository()
        try repository.write("plugins = [\"jsilver\"]\nsource_roots = [\"Sources/*\"]\n", to: "plumb.toml")
        
        // When
        let result = try run(sut, ["check"] + jsilver, in: repository)
        
        // Then
        #expect(result.output.contains("Sources/App/Page/Page.swift:1: error: "))
        #expect(result.output.contains(" [semicolon]\n"))
        #expect(result.output.hasSuffix(" ignored, \(Style.jsilver.rules.count) rules\n"))
    }
    
    @Test("Without the style that a repository asks for, it judges nothing and says which is missing")
    func refusesWithoutPlugin() throws {
        // Given
        let repository = try repository()
        try repository.write("plugins = [\"jsilver\"]\n", to: "plumb.toml")
        
        // When
        let result = try run(sut, ["check"], in: repository)
        
        // Then
        #expect(result.output.isEmpty)
        #expect(result.error.hasPrefix("plumb: plumb.toml: "))
        #expect(result.error.contains("`jsilver`"))
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository() throws -> TemporaryRepository {
        let repository = try TemporaryRepository()
        try repository.write("let width = 1;\n", to: "Sources/App/Page/Page.swift")
        
        return repository
    }
    
    private func run(
        _ program: URL,
        _ arguments: [String],
        in repository: TemporaryRepository
    ) throws -> (output: String, error: String) {
        let environment = ProcessInfo.processInfo.environment
        let process = ChildProcess(program, arguments: arguments, environment: environment, in: repository.folder)
        let result = try process.run()
        
        return (String(decoding: result.output, as: UTF8.self), String(decoding: result.error, as: UTF8.self))
    }
}
