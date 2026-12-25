//
//  SwiftNameCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for the names it introduces.
final class SwiftNameCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var names: [SwiftName] = []
    private let file: SwiftFile
    /// The types by their declarations, as far as what a name is a member of matters.
    private let types: [SyntaxIdentifier: SwiftType]
    
    // MARK: - Initializer
    init(file: SwiftFile, types: [SyntaxIdentifier: SwiftType] = [:]) {
        self.file = file
        self.types = types
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .struct)
    }
    
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .class)
    }
    
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .enum)
    }
    
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .actor)
    }
    
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .protocol)
    }
    
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .typealias)
    }
    
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .associatedtype)
    }
    
    /// One with a `let` before it, as in `<let count: Int>`, is a value.
    override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.specifier?.tokenKind == .keyword(.let) ? .let : .genericParameter)
    }
    
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .func, isInherited: isOverride(node.modifiers))
    }
    
    override func visit(_ node: MacroDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .macro)
    }
    
    override func visit(_ node: EnumCaseElementSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .case)
    }
    
    override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
        let variable = node.parent?.parent?.parent?.as(VariableDeclSyntax.self)
        
        return add(node.identifier, specifier(of: Syntax(node)), isInherited: variable.map { isOverride($0.modifiers) })
    }
    
    override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.firstName, node.secondName, isInherited: isOfOverride(node))
    }
    
    override func visit(_ node: EnumCaseParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.firstName, node.secondName)
    }
    
    override func visit(_ node: ClosureParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.firstName, node.secondName)
    }
    
    override func visit(_ node: ClosureShorthandParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.name, nil)
    }
    
    /// The name that a setter or an observer has for the value.
    override func visit(_ node: AccessorParametersSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.name, nil)
    }
    
    /// One that is captured under the name it has is no new name.
    override func visit(_ node: ClosureCaptureSyntax) -> SyntaxVisitorContinueKind {
        node.initializer == nil ? .visitChildren : add(node.name, .let)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func add(
        _ name: TokenSyntax,
        _ kind: SwiftName.Kind,
        isInherited: Bool? = nil
    ) -> SyntaxVisitorContinueKind {
        let group = group(around: name)
        names.append(SwiftName(
            token: name,
            kind: kind,
            file: file,
            owner: group.map { owner($0) },
            type: group.flatMap { types[$0.id] },
            isInherited: isInherited ?? false
        ))
        
        return .visitChildren
    }
    
    /// Adds the label and the name of a parameter. The name is its own function's to choose, whatever the label is.
    private func addParameter(
        _ first: TokenSyntax?,
        _ second: TokenSyntax?,
        isInherited: Bool = false
    ) -> SyntaxVisitorContinueKind {
        for (name, isInherited) in [(first, isInherited), (second, false)] {
            if let name, name.tokenKind != .wildcard {
                _ = add(name, .parameter, isInherited: isInherited)
            }
        }
        
        return .visitChildren
    }
    
    private func isOverride(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.tokenKind == .keyword(.override) }
    }
    
    /// Whether `parameter` is one of a function, an initializer or a subscript that overrides another.
    private func isOfOverride(_ parameter: FunctionParameterSyntax) -> Bool {
        var parent = parameter.parent
        while let current = parent, !current.is(MemberBlockItemSyntax.self), !current.is(CodeBlockItemSyntax.self) {
            if let declaration = current.asProtocol(WithModifiersSyntax.self) {
                return isOverride(declaration.modifiers)
            }
            
            parent = current.parent
        }
        
        return false
    }
    
    /// The type or the extension that `name` is written in, or none where it is at the top or in a body.
    private func group(around name: TokenSyntax) -> (any DeclGroupSyntax)? {
        // The declaration of a type is around its name and is not what the type is a member of.
        let isType = name.parent?.isProtocol(DeclGroupSyntax.self) == true
        var parent = isType ? name.parent?.parent : name.parent
        while let current = parent {
            guard !current.isBody else { return nil }
            
            if let group = current.asProtocol(DeclGroupSyntax.self) {
                return group
            }
            
            parent = current.parent
        }
        
        return nil
    }
    
    private func owner(_ group: some DeclGroupSyntax) -> SwiftName.Owner {
        let name = group.asProtocol(NamedDeclSyntax.self)?.name.name
        let extended = group.as(ExtensionDeclSyntax.self)?.extendedType.trimmedDescription
        
        return SwiftName.Owner(name: name ?? extended ?? "", inheritedTypes: group.inheritedTypes)
    }
    
    /// The `let` or `var` that a name in a pattern is bound by. A `for` without one binds by `let`.
    private func specifier(of node: Syntax) -> SwiftName.Kind {
        var parent = node.parent
        while let current = parent, !current.is(CodeBlockItemSyntax.self) {
            let specifier = current.as(VariableDeclSyntax.self)?.bindingSpecifier
                ?? current.as(OptionalBindingConditionSyntax.self)?.bindingSpecifier
                ?? current.as(ValueBindingPatternSyntax.self)?.bindingSpecifier
            if let specifier {
                return SwiftName.Kind(rawValue: specifier.text) ?? .let
            }
            
            parent = current.parent
        }
        
        return .let
    }
}
