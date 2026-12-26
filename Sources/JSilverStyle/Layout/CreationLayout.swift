//
//  CreationLayout.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct CreationLayout: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "creation-layout",
        sentence: """
            A call that makes a value and breaks the line before an argument has each on a line of its own, and begins \
            the next with `)`.
            """,
        reason: "What a value is made of is read as a list, one part on a line. Two on one line hide the second.",
        limitation: """
            A call is taken to make a value where its name begins with a capital or is `init`. An element of an array \
            or a dictionary may be the row of a table, which reads best on few lines, and is passed over.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        let page = Page(name: "a",
                                        size: 1)
                        let leaf = Book.Leaf(
                            page: page, place: 1,
                            hand: .left
                        )
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    let page = Page(
                        name: "a",
                        size: 1
                    )
                    let book = Book(name: "b", pages: [
                        Page(name: "a", size: 1,
                             hand: .left),
                        page
                    ])
                    print(page,
                          book)
                    """
            ])
        ]
    )
    
    static let standard: CreationLayout? = CreationLayout()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.nodes(FunctionCallExprSyntax.self).compactMap { call in
            guard let closing = call.rightParen, isCreation(call), !isElement(call) else { return nil }
            
            let starts = call.arguments.compactMap { $0.firstToken(viewMode: .sourceAccurate) }
            let gaps = (starts + [closing]).map { Gap(before: $0, in: file) }
            guard
                gaps.dropLast().contains(where: \.hasLineBreak),
                !gaps.allSatisfy(\.hasLineBreak)
            else { return nil }
            
            return Finding(
                file.location(of: call.calledExpression),
                "the call takes more than one line; put each argument on one of its own, and begin the next with `)`"
            )
        }
    }
    
    // MARK: - Private
    private func isCreation(_ call: FunctionCallExprSyntax) -> Bool {
        let called = call.calledExpression.as(GenericSpecializationExprSyntax.self)?.expression ?? call.calledExpression
        let name = called.as(MemberAccessExprSyntax.self)?.declName ?? called.as(DeclReferenceExprSyntax.self)
        
        return name.map { $0.baseName.text == "init" || $0.baseName.text.first?.isUppercase == true } ?? false
    }
    
    private func isElement(_ call: FunctionCallExprSyntax) -> Bool {
        call.parent?.is(ArrayElementSyntax.self) == true || call.parent?.is(DictionaryElementSyntax.self) == true
    }
}
