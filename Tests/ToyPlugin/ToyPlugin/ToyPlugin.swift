//
//  ToyPlugin.swift
//  ToyPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint
import LintPlugin
import LintTestSupport

@main
struct ToyPlugin: Plugin {
    // MARK: - Property
    let name: RuleName = "toy-plugin"
    let style = Style(languages: [ToyLanguage()], rules: [LetterBan.self, ByteLimit.self])
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
