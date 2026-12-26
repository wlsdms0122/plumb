//
//  CodingAdvice.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import LintSwift

/// What a rule on names adds for a property whose key in what is coded can stay as it is.
struct CodingAdvice {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    /// Nothing where the type of `name` has no `CodingKeys` to give it another key.
    func text(for name: SwiftName) -> String {
        name.hasCodingKey ? ", and keep the key by `case … = \"\(name.text)\"` in `CodingKeys`" : ""
    }
    
    // MARK: - Private
}
