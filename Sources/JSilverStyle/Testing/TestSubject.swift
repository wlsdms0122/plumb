//
//  TestSubject.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct TestSubject: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-subject",
        sentence: "A test calls what it tests `sut`.",
        reason: """
            Among the values a test sets up, one is held to something. Under one name in every test it is found at \
            once, and a test that hides it behind a helper is seen to.
            """,
        limitation: """
            A test of whether something can be made at all has nothing to call `sut` and is passed by: an initializer \
            in `#expect(throws:)` or `Result`, or held to `nil`. There may be others, so this is a warning.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("A page opens")
                            func opens() {
                                let page = Page() // the sut
                                page.open()
                                #expect(page.isOpen)
                            }

                            @Test("A closed page does not turn")
                            func refusesToTurn() {
                                let page = Page()
                                #expect(throws: PageError.self) { try page.turn() }
                            }
                        }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Page/PageTests.swift", line: 3),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 10)
                ]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        let sut = Page()

                        @Test("A page opens")
                        func opens() {
                            sut.open()
                            #expect(sut.isOpen)
                        }

                        @Test("A page has a width", arguments: [Page(), Page(width: 2)])
                        func hasWidth(sut: Page) {
                            #expect(sut.width > 0)
                        }

                        @Test("No page is without a width")
                        func refusesNoWidth() {
                            #expect(throws: PageError.self) { try Page(width: 0) }
                        }

                        @Test("A page is read from its number alone")
                        func readsNumber() {
                            #expect(Page(text: "one") == nil)
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestSubject? = TestSubject()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in test: SwiftTest) -> [Finding] {
        guard
            let tokens = test.function.body?.tokens(viewMode: .sourceAccurate),
            !tokens.contains(where: { $0.text == "sut" }), !tokens.contains(where: isMakingAlone)
        else { return [] }
        
        return [Finding(test.location, "`\(test.name)` calls nothing `sut`; name what it tests so")]
    }
    
    // MARK: - Private
    /// Whether `token` is where a value is made to see whether it can be: it opens a closure of that alone, or is the
    /// `nil` that the value is held to.
    private func isMakingAlone(_ token: TokenSyntax) -> Bool {
        if token.tokenKind == .keyword(.nil) {
            let comparison = token.parent?.parent?.parent?.as(SequenceExprSyntax.self)
            
            return comparison?.elements.count == 3 && comparison?.elements.first.map(isMaking) == true
        }
        guard
            let closure = token.parent?.as(ClosureExprSyntax.self), closure.leftBrace.id == token.id,
            closure.statements.count == 1, isHoldingResult(closure),
            let expression = closure.statements.first?.item.as(ExprSyntax.self)
        else { return false }
        
        return isMaking(expression)
    }
    
    /// Whether what `closure` comes to is held to something: that of `#expect`, `#require` or `Result`.
    private func isHoldingResult(_ closure: ClosureExprSyntax) -> Bool {
        if let macro = closure.parent?.as(MacroExpansionExprSyntax.self) {
            return ["expect", "require"].contains(macro.macroName.text)
        }
        
        return closure.parent?.as(FunctionCallExprSyntax.self)?.calledExpression.trimmedDescription == "Result"
    }
    
    /// Whether `expression` is a call of a type, after `_ =`, `try` and `await`.
    private func isMaking(_ expression: ExprSyntax) -> Bool {
        if let sequence = expression.as(SequenceExprSyntax.self) {
            return sequence.elements.first?.is(DiscardAssignmentExprSyntax.self) == true
                && sequence.elements.last.map(isMaking) == true
        }
        if let attempt = expression.as(TryExprSyntax.self) {
            return isMaking(attempt.expression)
        }
        if let wait = expression.as(AwaitExprSyntax.self) {
            return isMaking(wait.expression)
        }
        
        let called = expression.as(FunctionCallExprSyntax.self)?.calledExpression
        let name = called?.as(DeclReferenceExprSyntax.self) ?? called?.as(MemberAccessExprSyntax.self)?.declName
        
        return name.map { $0.baseName.text == "init" || $0.baseName.text.first?.isUppercase == true } ?? false
    }
}
