//
//  OneType.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct OneType: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "one-type",
        sentence: "A file declares one type at its top.",
        reason: "A type is found by the name of its file. Nobody who looks for the second one in a file finds it.",
        limitation: "A script, which is one file with all it needs, is not looked at.",
        severity: .error,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "struct Page {\n    let leaf: Leaf\n}\n\nprivate struct Leaf {}"],
                findings: [Location("Sources/App/Page/Page.swift", line: 5)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        struct Leaf {}
                    }

                    typealias Sheet = Page
                    """,
                "Sources/App/Screen/Screen.swift": """
                    #if os(macOS)
                    struct Screen {}
                    #else
                    class Screen {}
                    #endif
                    """,
                "tool/draw.swift": "struct Pen {}\nstruct Sheet {}\n\nprint(Sheet())"
            ])
        ]
    )
    
    static let standard: OneType? = OneType()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in outline: SwiftOutline) -> [Finding] {
        let name = SourceName(outline.file.path)
        guard !outline.isScript else { return [] }
        guard let main = outline.types.first(where: { $0.name == name.type }) ?? outline.types.first else { return [] }
        
        var seen: Set<String> = [main.name]
        
        return outline.types.filter { seen.insert($0.name).inserted }.map { type in
            let isProtocol = type.kind == .protocol || main.kind == .protocol
            
            return Finding(
                type.location,
                "`\(type.name)` is beside `\(main.name)`; give it a file of its own"
                    + (isProtocol ? "" : ", or put it inside `\(main.name)` if nothing else uses it")
            )
        }
    }
    
    // MARK: - Private
}
