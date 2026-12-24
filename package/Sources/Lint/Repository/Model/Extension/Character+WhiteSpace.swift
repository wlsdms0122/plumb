//
//  Character+WhiteSpace.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

extension Character {
    /// Whether it is what a line is indented and ended with: a space, a tab or a carriage return.
    var isWhiteSpace: Bool {
        [" ", "\t", "\r"].contains(self)
    }
}
