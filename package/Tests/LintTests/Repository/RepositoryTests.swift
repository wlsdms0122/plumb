//
//  RepositoryTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Synchronization
import Testing
import Lint
import LintTestSupport

@Suite("Repository")
struct RepositoryTests {
    /// Counts how often it is read.
    private struct Counted: Subject {
        static let count = Mutex(0)
        
        let place = Place.path(.root)
        
        static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<Counted> {
            count.withLock { $0 += 1 }
            
            return ReadResult(subjects: [Counted()])
        }
    }
    
    /// Is read from another subject and says nothing of what that one could not read.
    private struct Derived: Subject {
        let place = Place.path(.root)
        
        static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<Derived> {
            ReadResult(subjects: repository.subjects(SourceFile.self).map { _ in Derived() })
        }
    }
    
    /// A content that counts how often it is read.
    private struct CountedContent: RepositoryContent {
        static let place = Place.content(word: "counted")
        static let count = Mutex(0)
        
        static func read(at folder: URL) throws -> CountedContent {
            count.withLock { $0 += 1 }
            
            return CountedContent()
        }
    }
    
    /// A content with the word of another.
    private struct Doubled: RepositoryContent {
        static let place = Place.content(word: "commit")
        
        static func read(at folder: URL) throws -> Doubled {
            Doubled()
        }
    }
    
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A content whose word another that was read before it has is unread", arguments: [false, true])
    func refusesTakenWord(isGiven: Bool) throws {
        // Given
        let sut = isGiven
            ? ContentSet([CommitLog(titles: [:]), Doubled()])
            : ContentSet(at: FileManager.default.temporaryDirectory)
        _ = try? sut.content(CommitLog.self)
        
        // When
        let error = #expect(throws: ReadFailure.self) { try sut.content(Doubled.self) }
        
        // Then
        #expect(error?.description == "commit:: another content has the word `commit`")
    }
    
    @Test("A subject is read once for all who ask")
    func readsOnce() {
        // Given
        let sut = Repository(ContentSet([]))
        
        // When
        let counts = [sut.subjects(Counted.self).count, sut.subjects(Counted.self).count]
        
        // Then
        #expect(counts == [1, 1])
        #expect(Counted.count.withLock(\.self) == 1)
    }
    
    @Test("A content is read once, also where another has taken the place of one beside it")
    func readsContentOnce() throws {
        // Given
        let sut = ContentSet(at: FileManager.default.temporaryDirectory)
        let replaced = sut.replacing(WorkingTree(files: []))
        
        // When
        for contents in [replaced, sut, replaced] {
            _ = try contents.content(CountedContent.self)
        }
        
        // Then
        #expect(CountedContent.count.withLock(\.self) == 1)
    }
    
    @Test("A content that is missing fails the subjects that ask for it")
    func failsSubjectsOfMissingContent() {
        // Given
        let sut = Repository(ContentSet([]))
        
        // When
        let result = sut.read(File.self)
        
        // Then
        #expect(result.subjects.isEmpty)
        #expect(result.failures.map(\.description) == [".: the repository was given no WorkingTree"])
    }
    
    @Test("What a subject is read from and could not be read is told with the subject", arguments: [false, true])
    func passesFailuresOn(isReadBefore: Bool) {
        // Given
        let sut = Repository(
            ContentSet([WorkingTree(files: [
                File(path: "a.toy", text: ""),
                File(path: "b.toy", bytes: Data([0xFF]))
            ])]),
            languages: [ToyLanguage()]
        )
        if isReadBefore {
            _ = sut.subjects(SourceFile.self)
        }
        
        // When
        let result = sut.read(Derived.self)
        
        // Then
        #expect(result.subjects.count == 1)
        #expect(result.failures == [ReadFailure(place: .path("b.toy"), reason: "it is not UTF-8")])
    }
    
    @Test("A path is in the innermost source root it is under, a source root in itself")
    func findsSourceRoot() {
        // Given
        let sut = Repository(ContentSet([]), sourceRoots: ["Sources/App", "Sources/App/Web"])
        
        // When
        let roots = [
            sut.sourceRoot(of: "Sources/App/Page/Page.swift"),
            sut.sourceRoot(of: "Sources/App/Web/Page.swift"),
            sut.sourceRoot(of: "Sources/App.swift"),
            sut.sourceRoot(of: "Sources/App")
        ]
        
        // Then
        #expect(roots == ["Sources/App", "Sources/App/Web", nil, "Sources/App"])
    }
    
    // MARK: - Public
    // MARK: - Private
}
