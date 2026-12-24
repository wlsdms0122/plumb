//
//  Location.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A place in a repository, and a line of it where it has lines.
public struct Location: Hashable, Comparable, Sendable, CustomStringConvertible {
    // MARK: - Property
    public let place: Place
    /// Counted from one.
    public let line: Int?
    
    public var description: String {
        line.map { "\(place):\($0)" } ?? place.text
    }
    
    // MARK: - Initializer
    public init(_ place: Place, line: Int? = nil) {
        self.place = place
        self.line = line
    }
    
    public init(_ path: Path, line: Int? = nil) {
        self.init(.path(path), line: line)
    }
    
    // MARK: - Public
    /// By place, then by line, one without a line first.
    public static func < (left: Location, right: Location) -> Bool {
        left.place == right.place ? (left.line ?? 0) < (right.line ?? 0) : left.place < right.place
    }
    
    // MARK: - Private
}
