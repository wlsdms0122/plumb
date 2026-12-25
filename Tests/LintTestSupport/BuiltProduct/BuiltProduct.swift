//
//  BuiltProduct.swift
//  LintTestSupport
//
//  Created by JSilver on 12/25/26.
//

import Foundation

/// An executable of this package, which was built beside the tests that depend on it.
public struct BuiltProduct {
    private final class Marker {}
    
    // MARK: - Property
    /// The folder that everything of this package is built into.
    public static let folder = Bundle(for: Marker.self).bundleURL.deletingLastPathComponent()
    
    public let location: URL
    
    // MARK: - Initializer
    public init(_ name: String) {
        location = Self.folder.appending(path: name)
    }
    
    // MARK: - Public
    // MARK: - Private
}
