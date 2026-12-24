//
//  TextEdit.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A replacement of a stretch of one file.
public struct TextEdit: Hashable, Comparable, Sendable {
    // MARK: - Property
    public let path: Path
    /// Offsets in the bytes of the file, each between two characters. An empty range inserts.
    public let range: Range<Int>
    public let replacement: String
    
    // MARK: - Initializer
    public init(path: Path, range: Range<Int>, replacement: String) {
        self.path = path
        self.range = range
        self.replacement = replacement
    }
    
    // MARK: - Public
    /// By path, then by where it starts, where it ends and what it puts there.
    public static func < (left: TextEdit, right: TextEdit) -> Bool {
        guard left.path == right.path, left.range == right.range else {
            return (left.path, left.range.lowerBound, left.range.upperBound)
                < (right.path, right.range.lowerBound, right.range.upperBound)
        }
        
        return left.replacement.utf8.lexicographicallyPrecedes(right.replacement.utf8)
    }
    
    /// Whether the two share a byte or an end, so that the order they are written in would show.
    public func touches(_ other: TextEdit) -> Bool {
        path == other.path
            && range.lowerBound <= other.range.upperBound
            && other.range.lowerBound <= range.upperBound
    }
    
    /// Whether `file` has a text, and the range starts and ends in it between two of its characters.
    func isWithin(_ file: File) -> Bool {
        guard file.text != nil, range.upperBound <= file.bytes.count else { return false }
        
        return [range.lowerBound, range.upperBound].allSatisfy { offset in
            offset == file.bytes.count || !UTF8.isContinuation(file.bytes[offset])
        }
    }
    
    // MARK: - Private
}
