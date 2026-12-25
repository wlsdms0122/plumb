//
//  Path+Literal.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

extension Path: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.init(value)
    }
}
