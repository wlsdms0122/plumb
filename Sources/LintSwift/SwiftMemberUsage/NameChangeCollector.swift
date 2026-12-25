//
//  NameChangeCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for the names it may change. A name that is not read for certain is taken for changed.
final class NameChangeCollector: SyntaxVisitor {
    /// An expression that a name begins, as far as what is done to it is done to the variable.
    private struct Access {
        let expression: Syntax
        /// Whether it is the variable itself and not a part of it.
        let isWhole: Bool
    }
    
    // MARK: - Property
    private(set) var change: NameChange
    
    /// The operators that change neither side.
    private let readingOperators: Set<String> = [
        "+", "-", "*", "/", "%", "&+", "&-", "&*", "&", "|", "^", "<<", ">>", "&<<", "&>>", "~", "!", "&&", "||", "??",
        "==", "!=", "===", "!==", "<", ">", "<=", ">=", "...", "..<", "~="
    ]
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.change = NameChange(file: file)
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: LabeledExprSyntax) -> SyntaxVisitorContinueKind {
        if let label = node.label {
            change.labels.insert(label.name)
        }
        
        return .visitChildren
    }
    
    /// A protocol that asks for a setter has the variable changed through it.
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        for variable in node.memberBlock.members.compactMap({ $0.decl.as(VariableDeclSyntax.self) }) {
            for binding in variable.bindings {
                if
                    let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.name,
                    case let .accessors(accessors) = binding.accessorBlock?.accessors,
                    accessors.contains(where: { $0.accessorSpecifier.tokenKind == .keyword(.set) })
                {
                    change.changed.insert(name)
                }
            }
        }
        
        return .visitChildren
    }
    
    /// What is overridden is a variable to whatever overrides it.
    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        if node.modifiers.contains(where: { $0.name.tokenKind == .keyword(.override) }) {
            change.changed.formUnion(names(in: node))
        }
        
        return .visitChildren
    }
    
    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        guard let name = node.baseName.identifier?.name else { return .visitChildren }
        guard node.parent?.is(KeyPathPropertyComponentSyntax.self) != true else {
            change.changed.insert(name)
            return .visitChildren
        }
        
        var start = Syntax(node)
        var isOwn = true
        if let member = node.parent?.as(MemberAccessExprSyntax.self), member.declName.id == node.id {
            start = Syntax(member)
            isOwn = member.base?.as(DeclReferenceExprSyntax.self)?.baseName.tokenKind == .keyword(.self)
        }
        
        let access = access(from: start)
        guard isChange(access) else { return .visitChildren }
        
        if isOwn, access.isWhole, let initializer = initializer(assigning: name, in: access.expression) {
            change.initialized[initializer.id, default: [:]][name, default: 0] += 1
        } else {
            change.changed.insert(name)
        }
        
        return .visitChildren
    }
    
    // MARK: - Public
    // MARK: - Private
    private func names(in variable: VariableDeclSyntax) -> [String] {
        variable.bindings.compactMap { $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.name }
    }
    
    /// The widest expression around `start` that is it or a part of it: `page.title` around `page`.
    private func access(from start: Syntax) -> Access {
        var access = Access(expression: start, isWhole: true)
        while let parent = access.expression.parent {
            let isPart = parent.as(MemberAccessExprSyntax.self)?.base?.id == access.expression.id
                || parent.as(SubscriptCallExprSyntax.self)?.calledExpression.id == access.expression.id
                || parent.is(OptionalChainingExprSyntax.self) || parent.is(ForceUnwrapExprSyntax.self)
            let isAround = parent.is(TryExprSyntax.self) || parent.is(AwaitExprSyntax.self)
                || parent.is(UnsafeExprSyntax.self)
            
            if isPart || isAround {
                access = Access(expression: parent, isWhole: access.isWhole && isAround)
            } else if parent.is(LabeledExprSyntax.self), let tuple = parent.parent?.parent?.as(TupleExprSyntax.self) {
                access = Access(expression: Syntax(tuple), isWhole: false)
            } else {
                break
            }
        }
        
        return access
    }
    
    private func isChange(_ access: Access) -> Bool {
        guard let parent = access.expression.parent else { return false }
        
        if let call = parent.as(FunctionCallExprSyntax.self) {
            return call.calledExpression.id == access.expression.id
        }
        if let prefix = parent.as(PrefixOperatorExprSyntax.self) {
            return !readingOperators.contains(prefix.operator.text)
        }
        if let elements = parent.as(ExprListSyntax.self) {
            return isChange(access, among: Array(elements))
        }
        
        return parent.is(InOutExprSyntax.self) || parent.is(PostfixOperatorExprSyntax.self)
    }
    
    /// Whether an operator beside it changes it. That of an assignment changes what is before it.
    private func isChange(_ access: Access, among elements: [ExprSyntax]) -> Bool {
        guard let index = elements.firstIndex(where: { $0.id == access.expression.id }) else { return true }
        
        let next = index + 1 < elements.count ? elements[index + 1] : nil
        let previous = index > 0 ? elements[index - 1] : nil
        let isWritten = next.map { next in
            next.is(AssignmentExprSyntax.self)
                || next.as(BinaryOperatorExprSyntax.self).map { !readingOperators.contains($0.operator.text) } == true
        } ?? false
        let isRight = previous?.as(BinaryOperatorExprSyntax.self).map { operation in
            !readingOperators.contains(operation.operator.text) && !operation.operator.text.hasSuffix("=")
        } ?? false
        
        return isWritten || isRight
    }
    
    /// The initializer of a type whose body has the assignment to `expression` as a statement of its own, so that it is
    /// carried out once. One that calls another of the type, which has given every variable a value, is none. Nor is
    /// one of a class that has `name` from the class above it.
    private func initializer(assigning name: String, in expression: Syntax) -> InitializerDeclSyntax? {
        guard
            let elements = expression.parent?.as(ExprListSyntax.self),
            Array(elements).dropFirst().first?.is(AssignmentExprSyntax.self) == true,
            let item = elements.parent?.parent?.as(CodeBlockItemSyntax.self),
            let body = item.parent?.parent?.as(CodeBlockSyntax.self),
            let initializer = body.parent?.as(InitializerDeclSyntax.self),
            let owner = initializer.parent?.parent?.parent?.parent, !owner.is(ExtensionDeclSyntax.self),
            owner.as(ClassDeclSyntax.self).map({ $0.inheritanceClause == nil || declares(name, in: $0) }) ?? true
        else { return nil }
        
        let isDelegating = body.tokens(viewMode: .sourceAccurate).contains { token in
            token.tokenKind == .keyword(.`init`)
                && token.previousToken(viewMode: .sourceAccurate)?.tokenKind == .period
                && token.previousToken(viewMode: .sourceAccurate)?.previousToken(viewMode: .sourceAccurate)?.tokenKind
                == .keyword(.self)
        }
        
        return isDelegating ? nil : initializer
    }
    
    private func declares(_ name: String, in node: ClassDeclSyntax) -> Bool {
        node.memberBlock.members.contains { member in
            member.decl.as(VariableDeclSyntax.self).map { names(in: $0).contains(name) } == true
        }
    }
}
