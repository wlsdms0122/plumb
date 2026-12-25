//
//  ConfigurationError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Why a configuration does not read.
public struct ConfigurationError: Error, Hashable, Sendable, CustomStringConvertible {
    // MARK: - Property
    /// The place of the file.
    public let path: Path
    /// The line that is wrong, where it is known.
    public let line: Int?
    /// One line. It names a key by the way to it: `rules.comment-length.limit`.
    public let reason: String
    
    public var description: String {
        "\(Location(path, line: line)): \(reason)"
    }
    
    // MARK: - Initializer
    init(path: Path, line: Int? = nil, reason: String) {
        self.path = path
        self.line = line
        self.reason = reason.onOneLine
    }
    
    // MARK: - Public
    // MARK: - Private
}
