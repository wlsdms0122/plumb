//
//  FileHeader.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct FileHeader: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "file-header",
        sentence: "A Swift file in a source root opens with `//` and then the name of the file.",
        reason: """
            The header says what the file is wherever the file is read, also where its path is not shown. One that \
            names another file is left over from a copy or a move.
            """,
        limitation: "What follows the two lines is not looked at.",
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        //
                        //  Leaf.swift
                        //  Application
                        //
                        //  Created by JSilver on 1/2/26.
                        //

                        struct Page {}
                        """,
                    "Sources/App/Page/Side.swift": "import Foundation\n\nenum Side {}",
                    "Sources/App/Page/Width.swift": "// The width of a page.\nstruct Width {}",
                    "Sources/App/Page/Depth.swift": "//\n// As wide as in Width.swift\nstruct Depth {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Side.swift", line: 1),
                    Location("Sources/App/Page/Width.swift", line: 1),
                    Location("Sources/App/Page/Depth.swift", line: 1)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        //
                        //  Page.swift
                        //  Application
                        //
                        //  Created by JSilver on 1/2/26.
                        //

                        struct Page {}
                        """,
                    "Sources/App/Page/Side.swift": """
                        //
                        //  Side.swift
                        //

                        import Foundation

                        enum Side {}
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        // swiftlint:disable all
                        struct Page {}
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        /* A page. */
                        struct Page {}
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        #if DEBUG
                        import Foundation
                        #endif
                        struct Page {}
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example(
                [
                    "Package.swift": "// swift-tools-version: 6.0\n\nimport PackageDescription",
                    "Sources/App/Page/Page+Side.swift": """
                        //
                        //  Page+Side.swift
                        //  PageKit
                        //

                        extension Page {}
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: FileHeader? = FileHeader()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let header = ["//", "//  \(file.path.name)"]
        guard file.root != nil, (1 ... header.count).map(file.text(ofLine:)) != header else { return [] }
        
        return [
            Finding(
                Location(file.path, line: 1),
                "the file does not open with its header; write `//` and `\(header[1])` on two lines",
                fix: fix(writing: header, to: file)
            )
        ]
    }
    
    // MARK: - Private
    /// Puts right a header that is there, or writes one where the file opens with code. A comment of another shape may
    /// say something that a header would push away from what it is about.
    private func fix(writing header: [String], to file: SwiftFile) -> Fix? {
        if HeaderLine().isHeader(file) {
            let range = 0 ..< file.offset(ofLine: header.count + 1)
            
            return Fix([TextEdit(path: file.path, range: range, replacement: text(of: header, in: file))])
        }
        guard let first = file.text.first, !first.isWhitespace, !["/", "#"].contains(first) else { return nil }
        
        return Fix([TextEdit(path: file.path, range: 0 ..< 0, replacement: text(of: header + ["//", ""], in: file))])
    }
    
    private func text(of lines: [String], in file: SwiftFile) -> String {
        lines.map { $0 + file.lineEnding }.joined()
    }
}
