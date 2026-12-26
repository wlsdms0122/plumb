//
//  NeedlessMark.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct NeedlessMark: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "needless-mark",
        sentence: "A protocol, an enum of cases alone and a namespace of one kind of static member have no mark.",
        reason: """
            Marks part what a type holds from what it offers and how it does it. Where all members are of one part \
            there is nothing to tell apart.
            """,
        limitation: """
            An enum with a type or an alias beside its cases, and a namespace with both properties and functions or \
            both private members and others, may have marks or not.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Paging.swift": """
                        protocol Paging {
                            // MARK: - Property
                            var title: String { get }

                            // MARK: - Public
                            func open()
                        }
                        """,
                    "Sources/App/Page/Side.swift": """
                        enum Side {
                            // MARK: - Property
                            /// The one read first.
                            case left
                            case right

                            // MARK: - Initializer
                            // MARK: - Public
                            // MARK: - Private
                        }
                        """,
                    "Sources/App/Page/Spacing.swift": """
                        enum Spacing {
                            // MARK: - Property

                            static let narrow = 4
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Paging.swift", line: 2),
                    Location("Sources/App/Page/Side.swift", line: 2),
                    Location("Sources/App/Page/Spacing.swift", line: 2)
                ],
                fixed: [
                    "Sources/App/Page/Paging.swift": """
                        protocol Paging {
                            var title: String { get }

                            func open()
                        }
                        """,
                    "Sources/App/Page/Side.swift": """
                        enum Side {
                            /// The one read first.
                            case left
                            case right
                        }
                        """,
                    "Sources/App/Page/Spacing.swift": """
                        enum Spacing {
                            static let narrow = 4
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        protocol Paging {
                          // MARK: - Property
                          #if DEBUG
                          var title: String { get }
                          #endif

                          // MARK: - Public
                          /* Opens it. */
                          func open()
                          // MARK: - Private
                          // swiftlint:disable:next all
                          func t()
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 2)],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        protocol Paging {
                          #if DEBUG
                          var title: String { get }
                          #endif

                          /* Opens it. */
                          func open()
                          // swiftlint:disable:next all
                          func t()
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Margin.swift": """
                    enum Margin {
                        // MARK: - Public
                        static func width(of side: Side) -> Int { unit * 2 }

                        // MARK: - Private
                        private static let unit = 4
                    }
                    """,
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        // MARK: - Property
                        // MARK: - Initializer
                        // MARK: - Public
                        // MARK: - Private
                    }
                    """,
                "Sources/App/Page/Side.swift": """
                    enum Side {
                        case left
                        case right

                        // MARK: - Property
                        var isFirst: Bool { self == .left }

                        // MARK: - Initializer
                        // MARK: - Public
                        // MARK: - Private
                    }
                    """
            ])
        ]
    )
    
    static let standard: NeedlessMark? = NeedlessMark()
    
    // MARK: - Initializer
    // MARK: - Public
    /// One for a type, since its marks are needless for one reason.
    func findings(in type: SwiftType) -> [Finding] {
        guard let first = type.marks.first, case let .needless(reason) = MarkUse(of: type) else { return [] }
        
        return [
            Finding(
                Location(type.file.path, line: first.line),
                "`\(type.name)` \(reason), so it has no parts to mark; take its marks out",
                fix: Fix(edits(removing: type.marks, from: type.file))
            )
        ]
    }
    
    // MARK: - Private
    /// One for each run of marks with nothing but blank lines between them.
    private func edits(removing marks: [Mark], from file: SwiftFile) -> [TextEdit] {
        var runs: [ClosedRange<Int>] = []
        for mark in marks {
            if let last = runs.last, (last.upperBound + 1 ..< mark.line).allSatisfy({ isBlank($0, in: file) }) {
                runs[runs.count - 1] = last.lowerBound ... mark.line
            } else {
                runs.append(mark.line ... mark.line)
            }
        }
        
        return runs.map { run in
            let lines = widened(run, in: file)
            let range = file.offset(ofLine: lines.lowerBound) ..< file.offset(ofLine: lines.upperBound + 1)
            
            return TextEdit(path: file.path, range: range, replacement: "")
        }
    }
    
    /// `run` with the blank lines that would be left at an end of the type, or be doubled.
    private func widened(_ run: ClosedRange<Int>, in file: SwiftFile) -> ClosedRange<Int> {
        var (first, last) = (run.lowerBound, run.upperBound)
        let isAtOpening = file.text(ofLine: first - 1).last { !$0.isWhitespace } == "{"
        if isAtOpening || isBlank(first - 1, in: file) {
            while isBlank(last + 1, in: file) {
                last += 1
            }
        }
        if file.text(ofLine: last + 1).first(where: { !$0.isWhitespace }) == "}" {
            while isBlank(first - 1, in: file) {
                first -= 1
            }
        }
        
        return first ... last
    }
    
    /// A mark stands between the braces of a type, so there is a line on both sides of it.
    private func isBlank(_ line: Int, in file: SwiftFile) -> Bool {
        file.text(ofLine: line).allSatisfy(\.isWhitespace)
    }
}
