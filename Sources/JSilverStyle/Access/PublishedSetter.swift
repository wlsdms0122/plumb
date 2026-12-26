//
//  PublishedSetter.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct PublishedSetter: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "published-setter",
        sentence: "A `@Published` property that is public is set by its own type alone.",
        reason: """
            State goes one way: whoever watches it asks its owner for a change. A setter in the open lets anyone \
            change it past the owner.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/PageModel.swift": """
                        public final class PageModel: ObservableObject {
                            @Published public var title = ""
                            @Published
                            public internal(set) var width = 1
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/PageModel.swift", line: 2),
                    Location("Sources/App/Page/PageModel.swift", line: 4)
                ]
            ),
            Example([
                "Sources/App/Page/PageModel.swift": """
                    public final class PageModel: ObservableObject {
                        @Published public private(set) var title = ""
                        @Published var width = 1
                        public var height = 1
                    }
                    """
            ])
        ]
    )
    
    static let standard: PublishedSetter? = PublishedSetter()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in access: SwiftAccess) -> [Finding] {
        guard
            [.public, .open].contains(access.level), !access.isSetter,
            let variable = access.declaration.as(VariableDeclSyntax.self),
            variable.attributes.attribute(named: "Published") != nil,
            !access.levels.contains(where: { $0.isSetter && $0.level == .private })
        else { return [] }
        
        return [
            Finding(
                access.location,
                "others can set it; write `\(access.level.rawValue) private(set)` and change it from its own type"
            )
        ]
    }
    
    // MARK: - Private
}
