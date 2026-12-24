//
//  PathTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
import Testing

@Suite("Path")
struct PathTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A path is written one way", arguments: [
        ("a/b", "a/b"), ("./a//b/", "a/b"), ("", "."), (".", ".")
    ])
    func normalizes(written: String, text: String) {
        // Given
        // When
        let sut = Path(written)
        
        // Then
        #expect(sut.text == text)
    }
    
    @Test("Only a path as it is written is read as one", arguments: [
        (".", true), ("a/b", true), ("./commit:1a", true),
        ("", false), ("/a", false), ("a/", false), ("a//b", false), ("./a", false), ("a/../b", false),
        ("commit:1a", false)
    ])
    func readsSpelling(text: String, isPath: Bool) {
        // Given
        // When
        let sut = Path(spelled: text)
        
        // Then
        #expect(sut == (isPath ? Path(text) : nil))
    }
    
    @Test("The parents of a path end at the root")
    func endsAtRoot() {
        // Given
        let sut: Path = "a/b.swift"
        
        // When
        let parents = [sut.parent, sut.parent?.parent, sut.parent?.parent?.parent]
        
        // Then
        #expect(parents == ["a", .root, nil])
    }
    
    @Test("A folder holds what is below it, not a folder whose name goes on, and is under itself")
    func holdsWhatIsBelow() {
        // Given
        let sut: Path = "a/b"
        
        // When
        let isInside = [sut.isInside("a"), sut.isInside(.root), sut.isInside("a/b"), Path("ab").isInside("a")]
        let isUnder = [sut.isUnder("a"), sut.isUnder(.root), sut.isUnder("a/b"), Path("ab").isUnder("a")]
        
        // Then
        #expect(isInside == [true, true, false, false])
        #expect(isUnder == [true, true, true, false])
    }
    
    @Test("The child toward a path is the next one down")
    func findsChild() {
        // Given
        let sut: Path = "a/b"
        
        // When
        let children = [sut.child(toward: "a/b/c/d"), Path.root.child(toward: "a/b"), sut.child(toward: "a/c")]
        
        // Then
        #expect(children == ["a/b/c", "a", nil])
    }
    
    @Test("The nearest folder of two files is the innermost that holds both", arguments: [
        ("a/b/c.swift", "a/b/d/e.swift", "a/b"),
        ("a/b/c.swift", "a/d/e.swift", "a"),
        ("a/b.swift", "c/d.swift", "."),
        ("a/b/c.swift", "a/bc/d.swift", "a")
    ])
    func findsNearestFolder(left: String, right: String, folder: String) {
        // Given
        let sut = Path(left)
        
        // When
        let nearest = sut.nearestFolder(holding: Path(right))
        
        // Then
        #expect(nearest == Path(folder))
    }
    
    @Test("An extension is what follows the last dot of the name", arguments: [
        ("a.b/c.d.swift", "swift"), ("a.b/c", nil), (".swift", "swift"), ("a.", "")
    ])
    func findsExtension(path: String, fileExtension: String?) {
        // Given
        let sut = Path(path)
        
        // When
        let result = sut.fileExtension
        
        // Then
        #expect(result == fileExtension)
    }
    
    // MARK: - Public
    // MARK: - Private
}
