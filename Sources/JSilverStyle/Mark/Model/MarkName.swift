//
//  MarkName.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

/// The marks a type is written with, in the order they stand.
enum MarkName: String, CaseIterable {
    case property = "Property"
    case initializer = "Initializer"
    case lifecycle = "Lifecycle"
    case test = "Test"
    case `public` = "Public"
    case `private` = "Private"
    
    // MARK: - Property
    /// Whether a type has it only where it has something to put there.
    var isOptional: Bool { [.lifecycle, .test].contains(self) }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
