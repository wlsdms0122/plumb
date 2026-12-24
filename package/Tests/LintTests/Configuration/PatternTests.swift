//
//  PatternTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
@testable import Lint

@Suite("Pattern")
struct PatternTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A pattern matches a whole path", arguments: [
        ("Parser", "Parser", true),
        ("Parser", "Parser/a.swift", false),
        ("Parser", "parser", false),
        ("Parser/*", "Parser/a.swift", true),
        ("Parser/*", "Parser", false),
        ("Parser/*", "Parser/a/b.swift", false),
        ("Parser/**", "Parser", true),
        ("Parser/**", "Parser/a/b.swift", true),
        ("Parser/**", "ParserTests/a.swift", false),
        ("**/a.swift", "a.swift", true),
        ("**/a.swift", "b/c/a.swift", true),
        ("**/a.swift", "b/ba.swift", false),
        ("a/**/b", "a/b", true),
        ("a/**/b", "a/c/d/b", true),
        ("*.swift", "a.swift", true),
        ("*.swift", "a/b.swift", false),
        ("a**b", "acb", true),
        ("a**b", "a/b", false),
        ("a?", "ab", false),
        ("a?", "a?", true),
        (".", ".", true),
        (".", "a", false),
        ("**", ".", true)
    ])
    func matchesPath(pattern: String, path: String, isMatch: Bool) throws {
        // Given
        let sut = try #require(Pattern(pattern))
        
        // When
        let result = sut.matches(.path(Path(path)), from: .root)
        
        // Then
        #expect(result == isMatch)
    }
    
    @Test("A pattern is matched from the folder it is written in and names nothing outside it", arguments: [
        ("*.swift", "a/b/c.swift", true),
        ("*.swift", "a/c.swift", false),
        (".", "a/b", true),
        ("**", "a/b", true),
        ("**", "a", false),
        ("a/b/*.swift", "a/b/c.swift", false)
    ])
    func matchesFromFolder(pattern: String, path: String, isMatch: Bool) throws {
        // Given
        let sut = try #require(Pattern(pattern))
        
        // When
        let result = sut.matches(.path(Path(path)), from: "a/b")
        
        // Then
        #expect(result == isMatch)
    }
    
    @Test("The place of a content is matched as it is written, and is no path")
    func matchesContent() throws {
        // Given
        let sut = try #require(Pattern("commit:1a"))
        let any = try #require(Pattern("commit:*"))
        let path = try #require(Pattern("./commit:1a"))
        
        // When
        let content = Place.content(word: "commit", name: "1a")
        let results = [sut, any, path].map { $0.matches(content, from: .root) }
        
        // Then
        #expect(results == [true, false, false])
        #expect(path.matches(.path("commit:1a"), from: .root))
        #expect(!sut.matches(.path("commit:1a"), from: .root))
    }
    
    @Test("A text with a name in it that no file or folder can have is no pattern", arguments: [
        "", "/a", "a/", "a//b", "./a", "./", "a/.", "a/./b", "../a", "a/..", "..", "./Commit:1a", "././commit:1a"
    ])
    func refuses(text: String) {
        // Given
        // When
        let sut = Pattern(text)
        
        // Then
        #expect(sut == nil)
    }
    
    // MARK: - Public
    // MARK: - Private
}
