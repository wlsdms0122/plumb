//
//  PathTable.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// Something for each of several paths, as one object with the paths for its keys.
struct PathTable<Element: Codable>: Codable {
    // MARK: - Property
    let elements: [Path: Element]
    
    // MARK: - Initializer
    init(_ elements: [Path: Element]) {
        self.elements = elements
    }
    
    init(from decoder: any Decoder) throws {
        let entries = try decoder.singleValueContainer().decode([String: Element].self)
        
        var elements: [Path: Element] = [:]
        for (text, element) in entries {
            guard let path = Path(spelled: text) else {
                throw DecodingError.dataCorrupted(DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "its key `\(text)` is no path"
                ))
            }
            
            elements[path] = element
        }
        
        self.elements = elements
    }
    
    // MARK: - Public
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(Dictionary(uniqueKeysWithValues: elements.map { ($0.text, $1) }))
    }
    
    // MARK: - Private
}
