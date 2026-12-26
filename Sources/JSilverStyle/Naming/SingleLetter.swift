//
//  SingleLetter.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct SingleLetter: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "single-letter",
        sentence: "A name is one letter only where the letter is one of `allowed`.",
        reason: """
            A letter that stands for a thing by convention, as `x` does for a coordinate, is its name. Any other has \
            the reader go back to where it was given to learn what it is.
            """,
        limitation: """
            A generic parameter that is a type is not looked at: `T` has come to stand for any. Nor are the labels of \
            a tuple, a name an override takes or a key of what is coded: a case of `CodingKeys`, and a stored property \
            of a `Codable` type without them.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page<T> {
                            func sort(_ pages: [T], by p: (T) -> Int) -> [T] {
                                pages.sorted { a, b in p(a) < p(b) }
                            }
                        }
                        struct Grid<let n: Int> {
                            var width: Int {
                                get { 1 }
                                set(w) { store { [s = self] in s.keep(w) } }
                            }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 9),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ]
            ),
            Example([
                "Sources/App/Page/Point.swift": """
                    final class Point: Shape {
                        enum CodingKeys: String, CodingKey { case w }

                        let x: Int
                        let y: Int

                        override func move(a: Int, b other: Int) {}
                        static func < (left: Point, right: Point) -> Bool { left.x < right.x }
                    }
                    """
            ])
        ]
    )
    
    static let standard: SingleLetter? = SingleLetter(allowed: ["x", "y", "z"])
    
    /// The letters that have a meaning by themselves.
    let allowed: [String]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in name: SwiftName) -> [Finding] {
        guard name.kind != .genericParameter, !name.isCodingKey, !name.isInherited else { return [] }
        
        let letters = name.text.drop { $0 == "_" || $0 == "$" }
        guard letters.count == 1, letters.first?.isLetter == true, !allowed.contains(String(letters)) else { return [] }
        
        return [Finding(
            name.location,
            """
            `\(name.text)` does not say what it is; name it after what it stands for\(CodingAdvice().text(for: name))
            """
        )]
    }
    
    // MARK: - Private
}
