//
//  ImportOrder.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct ImportOrder: Rule {
    /// An import on lines of its own.
    private struct Entry {
        let declaration: ImportDeclSyntax
        let module: String
        /// Its lines and those of the comment right above it.
        let lines: ClosedRange<Int>
        
        var key: String { module.lowercased() }
    }
    
    // MARK: - Property
    static let description = RuleDescription(
        name: "import-order",
        sentence: "Imports follow each other in the order of the alphabet, by the names of their modules.",
        reason: """
            Each has one place whoever adds it, and is found without reading them all. An order by where a module \
            comes from would have to know that of every module.
            """,
        limitation: """
            Capitals make no difference, nor do attributes, access levels and what an import picks out of its module, \
            so imports of one module stay as they stand. A blank line, an `#if` and other code each part the imports \
            above from those below, and each part has an order of its own. An import that shares its line is passed \
            over, and so is one with a comment behind it that goes on below.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        import Foundation
                        import SwiftUI
                        import AppCore
                        @testable import App
                        import Combine
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 5)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        @testable import App
                        import AppCore
                        import Combine
                        import Foundation
                        import SwiftUI
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        //
                        //  Page.swift
                        //
                        import UIKit
                        // Reads the settings.
                        /* It is the only
                           one. */
                        import struct Foundation.URL // Never a path.
                        import func Darwin.open

                        import Yams
                        import AVFoundation
                        #if DEBUG
                            import OSLog
                            @_exported
                            import Combine
                        #endif
                        import os
                        import AppKit
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 8),
                    Location("Sources/App/Page/Page.swift", line: 9),
                    Location("Sources/App/Page/Page.swift", line: 12),
                    Location("Sources/App/Page/Page.swift", line: 15),
                    Location("Sources/App/Page/Page.swift", line: 19)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        //
                        //  Page.swift
                        //
                        import func Darwin.open
                        // Reads the settings.
                        /* It is the only
                           one. */
                        import struct Foundation.URL // Never a path.
                        import UIKit

                        import AVFoundation
                        import Yams
                        #if DEBUG
                            @_exported
                            import Combine
                            import OSLog
                        #endif
                        import AppKit
                        import os
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    import AVFoundation
                    import os
                    import OSLog
                    import struct SwiftUI.Color
                    import SwiftUI

                    @testable import App
                    """,
                "Sources/App/Page/Leaf.swift": "import Yams; import Combine\nimport AppCore",
                "Sources/App/Page/Side.swift": "import Yams\nimport Combine /* It is\n   here. */\nimport AppCore"
            ])
        ]
    )
    
    static let standard: ImportOrder? = ImportOrder()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.nodes(CodeBlockItemListSyntax.self)
            .flatMap { runs(in: $0, of: file) }
            .flatMap { findings(in: $0, of: file) }
    }
    
    // MARK: - Private
    /// The imports among `statements`, parted where one is not on the line after another.
    private func runs(in statements: CodeBlockItemListSyntax, of file: SwiftFile) -> [[Entry]] {
        statements.compactMap { entry(of: $0, in: file) }.reduce(into: []) { runs, entry in
            if let last = runs.last?.last, last.lines.upperBound + 1 == entry.lines.lowerBound {
                runs[runs.count - 1].append(entry)
            } else {
                runs.append([entry])
            }
        }
    }
    
    private func entry(of statement: CodeBlockItemSyntax, in file: SwiftFile) -> Entry? {
        guard
            let declaration = statement.item.as(ImportDeclSyntax.self),
            let module = declaration.path.first?.name.text,
            let opening = declaration.firstToken(viewMode: .sourceAccurate),
            isAlone(declaration, in: file)
        else { return nil }
        
        let line = file.line(of: declaration)
        var top = line
        for comment in IndentationGuide(file: file).comments(before: opening).reversed()
            where comment.upperBound + 1 == top {
            top = comment.lowerBound
        }
        
        // What a file opens with is about the file, or for a tool that reads its first line.
        return Entry(
            declaration: declaration,
            module: module,
            lines: (top == 1 ? line : top) ... file.lastLine(of: declaration)
        )
    }
    
    /// Whether nothing but a comment that ends there is on the lines of `declaration` beside it.
    private func isAlone(_ declaration: ImportDeclSyntax, in file: SwiftFile) -> Bool {
        let next = declaration.lastToken(viewMode: .sourceAccurate)?.nextToken(viewMode: .sourceAccurate)
        let rest = (declaration.trailingTrivia + (next?.leadingTrivia ?? [])).prefix { !$0.isNewline }
        let end = rest.reduce(declaration.endPositionBeforeTrailingTrivia) { $0 + $1.sourceLength }
        let last = file.lastLine(of: declaration)
        let isLast = next.map { $0.tokenKind == .endOfFile || file.line(of: $0) > last } ?? true
        
        return file.startsLine(declaration) && file.line(at: end) == last && isLast
    }
    
    private func findings(in run: [Entry], of file: SwiftFile) -> [Finding] {
        let fix = fix(run, in: file)
        
        return run.indices.compactMap { index in
            guard let other = run.prefix(index).first(where: { $0.key > run[index].key }) else { return nil }
            
            return Finding(
                file.location(of: run[index].declaration),
                "`\(run[index].module)` is imported after `\(other.module)`; put it above, as the alphabet has them",
                fix: fix
            )
        }
    }
    
    /// Puts the imports of `run` in order, each with its comments, and leaves the ends of the lines as they are.
    private func fix(_ run: [Entry], in file: SwiftFile) -> Fix {
        let ranges = run.map { entry in
            let start = file.offset(ofLine: entry.lines.lowerBound)
            let end = file.offset(ofLine: entry.lines.upperBound) + file.text(ofLine: entry.lines.upperBound).utf8.count
            
            return start ..< end
        }
        let order = run.indices.sorted { (run[$0].key, $0) < (run[$1].key, $1) }
        
        return Fix(zip(run.indices, order).filter { $0 != $1 }.map { index, other in
            TextEdit(path: file.path, range: ranges[index], replacement: file.text(in: ranges[other]))
        })
    }
}
