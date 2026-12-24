//
//  RuleName+Literal.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

extension RuleName: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.init(value)
    }
}
