//
//  PublicSurface.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct PublicSurface: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "public-surface",
        sentence: """
            Where a source root has its `surface_folder`, a type outside it is public only as an error or as what \
            another public type is made of.
            """,
        reason: """
            A library promises no more than those who use it need. What is under the surface stays free to change, \
            and a way around the surface does not compile.
            """,
        limitation: """
            A source root without that folder does not say what its surface is, and nothing in it is found. Types \
            are told apart by their names alone, and a function or an extension that is public is not looked at.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Feature/Reader.swift": "public struct Reader {}",
                    "Sources/App/Service/Page/PageCache.swift": "public struct PageCache {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Service/Page/PageCache.swift", line: 1)]
            ),
            Example(
                [
                    "Sources/App/Feature/Reader.swift": """
                        public struct Reader {
                            public func page() throws -> Page { Page(leaf: Leaf(), cache: PageCache()) }
                        }
                        """,
                    "Sources/App/Service/Page/Page.swift": """
                        public struct Page {
                            public let leaf: Leaf
                            let cache: PageCache
                        }
                        """,
                    "Sources/App/Service/Page/Leaf.swift": "public struct Leaf {}",
                    "Sources/App/Service/Page/PageCache.swift": "struct PageCache {}",
                    "Sources/App/Service/Page/PageError.swift": "public enum PageError: Error {}",
                    "Sources/Tool/Shape/Shape.swift": "public struct Shape {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: PublicSurface? = PublicSurface(surfaceFolder: "Feature")
    
    /// The folder at the top of a source root for what the outside meets.
    let surfaceFolder: String
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in interface: SwiftInterface) -> [Finding] {
        let offered = interface.types.filter { isOnSurface($0, of: interface) }
        guard !offered.isEmpty else { return [] }
        
        let reached = names(reachedFrom: offered + interface.types.filter(\.isError), in: interface)
        
        return interface.types.filter { !reached.contains($0.name) }.map { type in
            Finding(
                Location(type.path, line: type.line),
                """
                `\(type.name)` is public and nothing in `\(surfaceFolder)` gives it out; make it internal, and offer \
                what others need of it from `\(surfaceFolder)`
                """
            )
        }
    }
    
    // MARK: - Private
    private func isOnSurface(_ type: PublicType, of interface: SwiftInterface) -> Bool {
        interface.root.child(toward: type.path)?.name == surfaceFolder
    }
    
    /// The names of `types` and of all that they are made of.
    private func names(reachedFrom types: [PublicType], in interface: SwiftInterface) -> Set<String> {
        let uses = Dictionary(interface.types.map { ($0.name, $0.uses) }) { $0.union($1) }
        var reached: Set<String> = []
        var waiting = types.map(\.name)
        while let name = waiting.popLast() {
            if reached.insert(name).inserted {
                waiting += uses[name] ?? []
            }
        }
        
        return reached
    }
}
