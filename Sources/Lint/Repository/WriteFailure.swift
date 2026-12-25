//
//  WriteFailure.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation

/// A file that could not be written, and why.
public struct WriteFailure: Error, Hashable, CustomStringConvertible {
    // MARK: - Property
    public let place: Place
    /// One line.
    public let reason: String
    
    public var description: String { "\(place): \(reason)" }
    
    // MARK: - Initializer
    init(place: Place, cause: any Error) {
        self.place = place
        self.reason = (cause as NSError).systemReason.onOneLine
    }
    
    // MARK: - Public
    // MARK: - Private
}
