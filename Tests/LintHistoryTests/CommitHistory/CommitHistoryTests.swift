//
//  CommitHistoryTests.swift
//  LintHistoryTests
//
//  Created by JSilver on 12/27/26.
//

import Foundation
import Lint
import LintHistory
import LintTestSupport
import Testing

@Suite("CommitHistory")
struct CommitHistoryTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("It holds the commits that lead to HEAD, each before those it was made on")
    func holdsWhatLeadsToHead() throws {
        // Given
        let repository = try TemporaryRepository()
        try commit("one", in: repository)
        try repository.git("checkout", "--quiet", "-b", "side")
        try commit("two\n\nWhy it is.\n\nKey: value", in: repository)
        try repository.git("checkout", "--quiet", "-")
        try commit("three", in: repository)
        try repository.git("merge", "--quiet", "--no-ff", "-m", "merged", "side")
        try repository.git("checkout", "--quiet", "-b", "elsewhere")
        try commit("not asked for", in: repository)
        try repository.git("checkout", "--quiet", "-")
        
        // When
        let sut = try CommitHistory.read(at: repository.folder)
        
        // Then
        #expect(sut.commits.first?.title == "merged")
        #expect(sut.commits.last?.title == "one")
        #expect(Set(sut.commits.map(\.title)) == ["merged", "three", "two", "one"])
        #expect(sut.commits.filter(\.isMerge).map(\.title) == ["merged"])
        #expect(sut.commits.last?.parents == [])
        #expect(sut.commits.first { $0.title == "two" }?.message == "two\n\nWhy it is.\n\nKey: value\n")
    }
    
    @Test("A repository with no commit has an empty history")
    func holdsNothing() throws {
        // Given
        let repository = try TemporaryRepository()
        
        // When
        let sut = try CommitHistory.read(at: repository.folder)
        
        // Then
        #expect(sut.commits.isEmpty)
    }
    
    @Test("What git does on this machine does not reach what is read")
    func passesOverSettings() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.git("config", "log.showSignature", "true")
        try repository.git("config", "i18n.logOutputEncoding", "ISO-8859-1")
        try repository.git("config", "color.ui", "always")
        try commit("그리다", in: repository)
        
        // When
        let sut = try CommitHistory.read(at: repository.folder)
        
        // Then
        #expect(sut.commits.map(\.title) == ["그리다"])
    }
    
    @Test("The history of a shallow clone is unread, and its reason says so")
    func refusesShallowClone() throws {
        // Given
        let repository = try TemporaryRepository()
        try commit("one", in: repository)
        try commit("two", in: repository)
        let clone = try TemporaryRepository()
        try clone.git("fetch", "--quiet", "--depth", "1", repository.folder.absoluteString, "HEAD")
        try clone.git("checkout", "--quiet", "FETCH_HEAD")
        let sut = CommitHistory.self
        
        // When
        let error = #expect(throws: CommitHistoryError.self) { try sut.read(at: clone.folder) }
        
        // Then
        #expect(error == .shallow)
    }
    
    @Test("A folder that is no repository fails with what git says")
    func tellsWhyGitFails() throws {
        // Given
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let sut = CommitHistory.self
        
        // When
        let error = #expect(throws: CommitHistoryError.self) { try sut.read(at: folder) }
        
        // Then
        #expect(error?.description.contains("not a git repository") == true)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func commit(_ message: String, in repository: TemporaryRepository) throws {
        try repository.git("commit", "--quiet", "--allow-empty", "-m", message)
    }
}
