//
//  ReadFailure.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation

/// Something of a repository that was asked for and could not be read, and why.
public struct ReadFailure: Error, Hashable, Comparable, CustomStringConvertible {
    // MARK: - Property
    public let place: Place
    /// One line.
    public let reason: String
    
    public var description: String { "\(place): \(reason)" }
    
    // MARK: - Initializer
    public init(place: Place, reason: String) {
        self.place = place
        self.reason = reason.onOneLine
    }
    
    init(place: Place, cause: any Error) {
        self.init(place: place, reason: (cause as NSError).systemReason)
    }
    
    // MARK: - Public
    public static func < (left: ReadFailure, right: ReadFailure) -> Bool {
        left.place == right.place
            ? left.reason.utf8.lexicographicallyPrecedes(right.reason.utf8)
            : left.place < right.place
    }
    
    // MARK: - Private
}
