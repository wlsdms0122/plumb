//
//  TokenSyntax+Name.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension TokenSyntax {
    /// The name it is, without the backticks a keyword is written in.
    var name: String {
        identifier?.name ?? text
    }
}
