//
//  MarkMember.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct MarkMember: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "mark-member",
        sentence: """
            What stands under a mark is what the mark names: properties under `Property`, what makes an instance under \
            `Initializer`, tests under `Test`, what is private under `Private` and what is not under `Public`.
            """,
        reason: """
            A mark tells a reader what they can pass over. One who reads what a type offers stops at `Private`, and \
            misses what is offered below it.
            """,
        limitation: """
            A member that two marks could name is found under neither: a property that is computed or static, one that \
            is private, and a static function, which may make an instance. What is under `Lifecycle`, under no mark or \
            under one of another name is not looked at, nor is a type that has marks for nothing.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // MARK: - Property
                            let title: String

                            init(title: String) {
                                self.title = title
                            }

                            // MARK: - Initializer
                            // MARK: - Public
                            func open() {}

                            private func load() {}

                            // MARK: - Private
                            func close() {}

                            var isOpen = false
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 13),
                    Location("Sources/App/Page/Page.swift", line: 16),
                    Location("Sources/App/Page/Page.swift", line: 18)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    final class Page: Screen {
                        private struct State {}

                        // MARK: - Property
                        private let title: String
                        var isEmpty: Bool { title.isEmpty }

                        // MARK: - Initializer
                        static func page() -> Page { Page(title: standard) }

                        // MARK: - Lifecycle
                        @objc private func appear() {}

                        // MARK: - Public
                        static func height(of page: Page) -> Int { 1 }

                        // MARK: - Private
                        private static let standard = "Page"

                        private init(title: String) {
                            self.title = title
                        }

                        private func load() {}

                        deinit {}
                    }
                    """,
                "Tests/AppTests/Page/PageTests.swift": """
                    import XCTest

                    final class PageTests: XCTestCase {
                        // MARK: - Test
                        func testOpens() {}

                        // MARK: - Public
                        func testPage(at place: Int) -> Page { Page() }
                    }
                    """,
                "Sources/App/Page/Paging.swift": """
                    protocol Paging {
                        // MARK: - Property
                        func open()
                    }
                    """
            ])
        ]
    )
    
    static let standard: MarkMember? = MarkMember()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        guard !MarkUse(of: type).isNeedless else { return [] }
        
        return type.ownMembers.compactMap { member in
            guard
                let mark = member.mark, let name = MarkName(rawValue: mark.name), name != .lifecycle,
                let marks = MarkMembership().marks(for: member), !marks.contains(name)
            else { return nil }
            
            let homes = marks.map { "`\($0.rawValue)`" }.sorted().joined(separator: " or ")
            
            return Finding(
                Location(type.file.path, line: member.line),
                "this is no member for `\(mark.name)`; put it under \(homes) of `\(type.name)`"
            )
        }
    }
    
    // MARK: - Private
}
