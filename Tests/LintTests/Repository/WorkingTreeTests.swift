//
//  WorkingTreeTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
@testable import Lint
import LintTestSupport
import Testing

@Suite("WorkingTree")
struct WorkingTreeTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("It holds what git tracks or would, and not what it ignores")
    func listsWhatGitWould() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("*.log", to: ".gitignore")
        try repository.write("tracked", to: "a/tracked name.txt")
        try repository.git("add", ".")
        try repository.write("new", to: "b/new.txt")
        try repository.write("ignored", to: "b/ignored.log")
        
        // When
        let sut = try WorkingTree.read(at: repository.folder)
        
        // Then
        #expect(sut.paths == [".gitignore", "a/tracked name.txt", "b/new.txt"])
        #expect(files(sut).map(\.text) == ["*.log", "tracked", "new"])
    }
    
    @Test("A file that is not text is held without a text")
    func holdsBytes() throws {
        // Given
        let bytes = Data([0x89, 0xFF, 0x00])
        let repository = try TemporaryRepository()
        try repository.write(bytes, to: "image.png")
        
        // When
        let sut = try WorkingTree.read(at: repository.folder)
        
        // Then
        #expect(files(sut).map(\.bytes) == [bytes])
        #expect(files(sut).map(\.text) == [nil])
    }
    
    @Test("A symbolic link is not held, and neither is what lies behind one")
    func leavesOutLinks() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("text", to: "folder/real.txt")
        try repository.write("text", to: "moved/file.txt")
        try repository.git("add", ".")
        try FileManager.default.removeItem(at: repository.folder.appending(path: "moved"))
        for (link, target) in [("file", "folder/real.txt"), ("folder link", "folder"), ("moved", "folder")] {
            try FileManager.default.createSymbolicLink(
                atPath: repository.folder.appending(path: link).path(percentEncoded: false),
                withDestinationPath: target
            )
        }
        try FileManager.default.createSymbolicLink(
            atPath: repository.folder.appending(path: "folder/file.txt").path(percentEncoded: false),
            withDestinationPath: "nowhere"
        )
        
        // When
        let sut = try WorkingTree.read(at: repository.folder)
        
        // Then
        #expect(sut.paths == ["folder/real.txt"])
    }
    
    @Test("A tracked file that is gone from the disk is not held")
    func leavesOutDeletedFiles() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("kept", to: "kept.txt")
        try repository.write("deleted", to: "folder/deleted.txt")
        try repository.git("add", ".")
        try FileManager.default.removeItem(at: repository.folder.appending(path: "folder"))
        
        // When
        let sut = try WorkingTree.read(at: repository.folder)
        
        // Then
        #expect(sut.paths == ["kept.txt"])
    }
    
    @Test("A repository inside, a submodule or not, keeps its files to itself", arguments: [true, false])
    func leavesOutInnerRepositories(isTracked: Bool) throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("own", to: "own.txt")
        try repository.write("inner", to: "inner/file.txt")
        try repository.git("init", "--quiet", "inner")
        try repository.git("-C", "inner", "add", ".")
        try repository.git("-C", "inner", "commit", "--quiet", "--message", "first")
        if isTracked {
            try repository.git("add", ".")
        }
        
        // When
        let sut = try WorkingTree.read(at: repository.folder)
        
        // Then
        #expect(sut.paths == ["own.txt"])
    }
    
    @Test("The files of a repository begun inside a folder that was tracked are not held")
    func leavesOutTrackedInnerFiles() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("own", to: "own.txt")
        try repository.write("inner", to: "inner/deep/file.txt")
        try repository.git("add", ".")
        try repository.git("init", "--quiet", "inner")
        
        // When
        let sut = try WorkingTree.read(at: repository.folder)
        
        // Then
        #expect(sut.paths == ["own.txt"])
    }
    
    @Test("A folder is found in the repository around it")
    func locatesFolder() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("text", to: "a/b/file.txt")
        let sut = WorkingTree.self
        
        // When
        let (root, path) = try sut.locate(repository.folder.appending(path: "a/b"))
        
        // Then
        #expect(path == "a/b")
        #expect(try sut.read(at: root).paths == ["a/b/file.txt"])
    }
    
    @Test("A file that cannot be opened is unread when it is asked for, and the others are read")
    func reportsUnreadableFiles() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("open", to: "open.txt")
        try repository.write("shut", to: "shut.txt")
        try FileManager.default.setAttributes(
            [.posixPermissions: 0],
            ofItemAtPath: repository.folder.appending(path: "shut.txt").path(percentEncoded: false)
        )
        
        // When
        let sut = try WorkingTree.read(at: repository.folder)
        
        // Then
        let result = sut.files(at: sut.paths)
        #expect(result.subjects.map(\.path) == ["open.txt"])
        #expect(result.failures == [ReadFailure(place: .path("shut.txt"), reason: "Permission denied")])
        #expect(sut.removing(["shut.txt"]).files(at: sut.paths).failures.isEmpty)
    }
    
    @Test("What a folder that is shut holds is unread, and so is the folder where it cannot be listed", arguments: [
        (0o000, ["open.txt: read", "shut/tracked.txt: Permission denied", "shut: Permission denied"]),
        (0o444, ["open.txt: read", "shut/tracked.txt: Permission denied"]),
        (0o111, ["open.txt: read", "shut/tracked.txt: read", "shut: Permission denied"])
    ])
    func tellsShutFolders(permissions: Int, expected: [String]) throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("text", to: "shut/tracked.txt")
        try repository.git("add", ".")
        try repository.write("text", to: "open.txt")
        try repository.allow(permissions, at: "shut")
        defer { try? repository.allow(0o755, at: "shut") }
        let sut = Repository(ContentSet(at: repository.folder))
        
        // When
        let result = sut.read(File.self)
        
        // Then
        let read = result.subjects.map { "\($0.path): read" }
        #expect((read + result.failures.map(\.description)).sorted() == expected)
    }
    
    @Test("A folder that cannot be listed is told where git tracks nothing in it, and an ignored one is not")
    func tellsShutUntrackedFolders() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("*.build", to: ".gitignore")
        try repository.write("text", to: "a/it's shut/new.txt")
        try repository.write("text", to: "a.build/new.txt")
        for folder in ["a/it's shut", "a.build"] {
            try repository.allow(0o000, at: folder)
        }
        defer {
            for folder in ["a/it's shut", "a.build"] {
                try? repository.allow(0o755, at: folder)
            }
        }
        let sut = Repository(ContentSet(at: repository.folder))
        
        // When
        let result = sut.read(File.self)
        
        // Then
        #expect(result.subjects.map(\.path) == [".gitignore"])
        #expect(result.failures.map(\.description) == ["a/it's shut: Permission denied"])
    }
    
    @Test("A file whose path is not UTF-8 is unread at the folder above it whose path is")
    func tellsBrokenNames() {
        // Given
        let names = [Data("a/".utf8) + Data([0xFF]) + Data("/c.txt".utf8), Data([0xFF]), Data("a/b.txt".utf8)]
        
        // When
        let sut = WorkingTree(names: names, in: FileManager.default.temporaryDirectory, shut: [])
        
        // Then
        #expect(sut.paths == ["a/b.txt"])
        #expect(sut.failures.map(\.description) == [
            "a: a file in it has a path that is not UTF-8",
            ".: a file in it has a path that is not UTF-8"
        ])
    }
    
    @Test("Two files whose paths are the same letters composed and not are both unread")
    func tellsSamePaths() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("text", to: "a/b.txt")
        try repository.write("text", to: "a/\u{E9}.txt")
        try repository.track(Data("a/\u{E9}.txt".utf8))
        try repository.track(Data("a/e\u{301}.txt".utf8))
        let sut = Repository(ContentSet(at: repository.folder))
        
        // When
        let result = sut.read(File.self)
        
        // Then
        #expect(result.subjects.map(\.path) == ["a/b.txt"])
        #expect(result.failures.map(\.reason) == ["another file has the same path"])
        #expect(result.failures.map(\.place) == [.path("a/\u{E9}.txt")])
    }
    
    @Test("A folder without git throws what git says")
    func throwsWithoutGit() throws {
        // Given
        let folder = FileManager.default.temporaryDirectory.appending(path: "plumb-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let sut = WorkingTree.self
        
        // When
        let error = #expect(throws: RepositoryError.self) { try sut.read(at: folder) }
        
        // Then
        #expect(error?.description.contains("not a git repository") == true)
    }
    
    @Test("A tree that somebody else read has their texts and what they could not read, and opens a file of neither")
    func takesTexts() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("later", to: "a.txt")
        try repository.write(Data([0xFF]), to: "b.png")
        let failures = ["c.txt", "d"].map { ReadFailure(place: .path($0), reason: "shut") }
        
        // When
        let sut = WorkingTree(
            texts: ["a.txt": "first", "b.png": nil, "c.txt": nil],
            in: repository.folder,
            failures: failures
        )
        let read = sut.files(at: sut.paths)
        
        // Then
        #expect(sut.paths == ["a.txt", "b.png", "c.txt"])
        #expect(read.subjects.map(\.text) == ["first", nil])
        #expect(read.subjects.last?.bytes == Data([0xFF]))
        #expect(read.failures == [failures[0]])
        #expect(sut.failures == [failures[1]])
    }
    
    @Test("Git has a text of what was added with one, changed since or not, and of nothing else")
    func findsUntracked() throws {
        // Given
        let repository = try TemporaryRepository()
        for path in ["added.txt", "changed.txt", "a/\u{D55C} \u{E9}\t.txt", "taken out.txt"] {
            try repository.write("text", to: path)
        }
        try repository.write("", to: "empty.txt")
        try repository.git("add", ".")
        try repository.git("rm", "--cached", "taken out.txt")
        for path in ["changed.txt", "empty.txt", "intended.txt", "new.txt"] {
            try repository.write("later", to: path)
        }
        try repository.git("add", "--intent-to-add", "intended.txt")
        let sut = try WorkingTree.read(at: repository.folder)
        
        // When
        let untracked = try WorkingTree.untracked(sut.paths, in: repository.folder)
        
        // Then
        #expect(sut.paths.count == 7)
        #expect(untracked == ["empty.txt", "intended.txt", "new.txt", "taken out.txt"])
    }
    
    @Test("The folders are those that hold a file at some depth, and the root")
    func findsFolders() {
        // Given
        let sut = WorkingTree(files: [File(path: "a/b/c.txt", text: ""), File(path: "d.txt", text: "")])
        
        // When
        let folders = [sut.folders, sut.removing(["a/b/c.txt"]).folders]
        
        // Then
        #expect(folders == [[.root, "a", "a/b"], [.root]])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func files(_ tree: WorkingTree) -> [File] {
        tree.files(at: tree.paths).subjects
    }
}
