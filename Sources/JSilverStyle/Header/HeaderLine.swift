//
//  HeaderLine.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import LintSwift

/// Tells the lines that a file opens with, where they are a header.
struct HeaderLine {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    /// Whether `file` opens with a `//` alone and then the name of a Swift file, its own or another.
    func isHeader(_ file: SwiftFile) -> Bool {
        let name = file.text(ofLine: 2)
        let isName = name.hasPrefix("//") && name.dropFirst(2).split(whereSeparator: \.isWhitespace).count == 1
        
        return file.text(ofLine: 1) == "//" && isName && name.hasSuffix(".swift")
    }
    
    // MARK: - Private
}
