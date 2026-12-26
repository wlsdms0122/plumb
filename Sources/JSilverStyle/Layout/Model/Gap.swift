//
//  Gap.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import LintSwift
import SwiftSyntax

/// What is written between a token and the one before it.
struct Gap {
    // MARK: - Property
    /// In the bytes of the file.
    let range: Range<Int>
    let text: String
    
    /// Whether it is white space alone, so that another can stand in its place and no comment is lost.
    var isBlank: Bool { text.allSatisfy(\.isWhitespace) }
    var hasLineBreak: Bool { text.contains(where: \.isNewline) }
    
    // MARK: - Initializer
    init(before token: TokenSyntax, in file: SwiftFile) {
        let end = file.range(of: token).lowerBound
        let start = token.previousToken(viewMode: .sourceAccurate).map { file.range(of: $0).upperBound } ?? 0
        self.range = start ..< end
        self.text = file.text(in: start ..< end)
    }
    
    // MARK: - Public
    // MARK: - Private
}
