//
//  ViewHelperRead.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct ViewHelperRead: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "view-helper-read",
        sentence: "A function split off from a view takes what it reads as parameters, not from the view.",
        reason: """
            Its parameters say what the piece is made of, and with them it can become a view of its own. That a \
            property can be reached is no reason to: a view holds one because their lives are tied.
            """,
        limitation: """
            Looked at are the private functions with a result in a `View` or a `ViewModifier`. A property that the \
            function changes is not counted, and one with the name of something in the function is counted only after \
            `self`. A property that changes itself in a call, as an array does, is taken for one that is read.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/PageView.swift": """
                        struct PageView: View {
                            var body: some View { header(title) }

                            let title: String
                            let color: Color

                            private func header(_ title: String) -> some View {
                                Text(title).foregroundStyle(color)
                            }

                            #if DEBUG
                            private func frame() -> some View { Text(title) }
                            #endif
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/PageView.swift", line: 7),
                    Location("Sources/App/Page/PageView.swift", line: 12)
                ]
            ),
            Example([
                "Sources/App/Page/PageView.swift": """
                    struct PageView: View {
                        var body: some View { header(title, color: color) }

                        let title: String
                        let color: Color
                        @State private var isOpen = false

                        private func header(_ title: String, color: Color) -> some View {
                            Button(title) { isOpen = true }.foregroundStyle(color)
                        }

                        private func close() { if isOpen { isOpen = false } }
                    }
                    """
            ])
        ]
    )
    
    static let standard: ViewHelperRead? = ViewHelperRead()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        guard !Set(type.inheritedTypes).isDisjoint(with: ["View", "ViewModifier"]) else { return [] }
        
        let members = type.ownMembers.map(\.declaration)
        let properties = Set(members.compactMap { $0.as(VariableDeclSyntax.self) }
            .filter { !$0.modifiers.isStatic }
            .flatMap { $0.bindings.map(\.pattern.trimmedDescription) })
        
        return members.compactMap { $0.as(FunctionDeclSyntax.self) }.filter(isHelper).compactMap { function in
            let read = reads(in: function, of: properties)
            guard !read.isEmpty else { return nil }
            
            let names = read.map { "`\($0)`" }.joined(separator: ", ")
            
            return Finding(
                type.file.location(of: function.name),
                "`\(function.name.text)` reads \(names) from the view; take what it reads as parameters"
            )
        }
    }
    
    // MARK: - Private
    private func isHelper(_ function: FunctionDeclSyntax) -> Bool {
        function.modifiers.isPrivate && !function.modifiers.isStatic && function.signature.returnClause != nil
    }
    
    /// The ones of `properties` that `function` reads, each once, in order.
    private func reads(in function: FunctionDeclSyntax, of properties: Set<String>) -> [String] {
        let tokens = Array(function.tokens(viewMode: .sourceAccurate))
        let own = Set(tokens.filter(isDeclared).map(\.text))
        var read: [String] = []
        for token in tokens where properties.contains(token.text) && !read.contains(token.text) {
            guard let reference = token.parent?.as(DeclReferenceExprSyntax.self) else { continue }
            
            if let member = reference.parent?.as(MemberAccessExprSyntax.self), member.declName == reference {
                guard member.base?.trimmedDescription == "self", !isChanged(Syntax(member)) else { continue }
            } else {
                guard !own.contains(token.text), !isChanged(Syntax(reference)) else { continue }
            }
            read.append(token.text)
        }
        
        return read
    }
    
    /// Whether `token` is a name that a parameter or a pattern brings in.
    private func isDeclared(_ token: TokenSyntax) -> Bool {
        switch token.parent?.kind {
        case .identifierPattern, .functionParameter, .closureParameter, .closureShorthandParameter: true
        default: false
        }
    }
    
    /// Whether an assignment changes `value`, or a part of it.
    private func isChanged(_ value: Syntax) -> Bool {
        var whole = value
        while let parent = whole.parent {
            let isPart = parent.as(MemberAccessExprSyntax.self)?.base?.id == whole.id
                || parent.as(SubscriptCallExprSyntax.self)?.calledExpression.id == whole.id
                || parent.is(OptionalChainingExprSyntax.self)
            guard isPart else { break }
            
            whole = parent
        }
        guard
            let elements = whole.parent?.as(ExprListSyntax.self),
            let index = elements.firstIndex(where: { $0.id == whole.id }),
            let sign = elements[elements.index(after: index)...].first
        else { return false }
        
        return sign.is(AssignmentExprSyntax.self)
            || ["+=", "-=", "*=", "/=", "%="].contains(sign.trimmedDescription)
    }
}
