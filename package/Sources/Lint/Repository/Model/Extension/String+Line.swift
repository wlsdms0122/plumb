//
//  String+Line.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

extension String {
    /// The text with a space where a line of it ends.
    var onOneLine: String {
        split(whereSeparator: \.isNewline).joined(separator: " ")
    }
}
