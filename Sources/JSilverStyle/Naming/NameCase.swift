//
//  NameCase.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct NameCase: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "name-case",
        sentence: """
            The name of a type begins with a capital and any other with a small letter, and the words in it are joined \
            by capitals, not by `_`.
            """,
        reason: "Whether a name is a type or a value is read from its first letter, before anything is looked up.",
        limitation: """
            A `_` before a name or after it is no word's, and one between digits stands for a point: both are left. A \
            macro is not looked at, nor is a name an override takes or a key of what is coded: a case of `CodingKeys`, \
            and a stored property of a `Codable` type without them.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/page.swift": """
                        struct page<item> {
                            static let MaxWidth = 1
                            func turn_over() {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/page.swift", line: 1),
                    Location("Sources/App/Page/page.swift", line: 1),
                    Location("Sources/App/Page/page.swift", line: 2),
                    Location("Sources/App/Page/page.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page<Item> {
                        enum CodingKeys: String, CodingKey { case page_width }
                        enum Version { case v1_2 }

                        private let _width = 1
                        let url = "page_width"

                        static func + (left: Page, right: Page) -> Page { left }
                    }

                    struct Grid<let count: Int>: Codable {
                        let page_width: Int
                    }
                    """
            ])
        ]
    )
    
    static let standard: NameCase? = NameCase()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in name: SwiftName) -> [Finding] {
        guard name.kind != .macro, !name.isCodingKey, !name.isInherited else { return [] }
        guard let first = name.text.first(where: { $0 != "_" && $0 != "$" }), first.isLetter else { return [] }
        
        let isType = isType(name.kind)
        if isType ? first.isLowercase : first.isUppercase {
            let right = isType ? "names a type; begin it with a capital" : "names no type; begin it with a small letter"
            
            return [Finding(name.location, "`\(name.text)` \(right)\(CodingAdvice().text(for: name))")]
        }
        guard !isJoinedByUnderscore(name.text) else {
            return [Finding(
                name.location,
                """
                `\(name.text)` has a `_` between its words; join them by capitals\(CodingAdvice().text(for: name))
                """
            )]
        }
        
        return []
    }
    
    // MARK: - Private
    private func isType(_ kind: SwiftName.Kind) -> Bool {
        switch kind {
        case .struct, .class, .enum, .actor, .protocol, .typealias, .associatedtype, .genericParameter: true
        case .func, .macro, .case, .let, .var, .parameter: false
        }
    }
    
    private func isJoinedByUnderscore(_ text: String) -> Bool {
        let parts = text.split(separator: "_")
        
        return zip(parts, parts.dropFirst()).contains { left, right in
            left.last?.isNumber != true || right.first?.isNumber != true
        }
    }
}
