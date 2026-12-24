//
//  Style+JSilver.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

extension Style {
    /// The style of JSilver.
    public static let jsilver = Style(
        languages: [
            SwiftLanguage()
        ],
        rules: [
            FolderKind.self,
            SiblingCycle.self,
            MarkOrder.self,
            TrailingComma.self,
            CommentLength.self,
            SpecificationCitation.self
        ]
    )
}
