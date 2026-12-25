//
//  TypeReferenceCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a declaration for the names of types it writes and does not declare. Of `Element.Frame` it is `Element`.
final class TypeReferenceCollector: SyntaxVisitor {
    // MARK: - Property
    var names: Set<String> { written.subtracting(declared) }
    
    private(set) var declared: Set<String> = []
    private var written: Set<String> = []
    
    /// The attributes of the compiler that are written as the name of a type is.
    private let compilerAttributes: Set<String> = [
        "GKInspectable", "IBAction", "IBDesignable", "IBInspectable", "IBOutlet", "IBSegueAction", "NSApplicationMain",
        "NSCopying", "NSManaged", "UIApplicationMain"
    ]
    
    // MARK: - Initializer
    init() {
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
        if let name = node.name.identifier?.name {
            written.insert(name)
        }
        
        return .visitChildren
    }
    
    /// An attribute is a type where it is a wrapper, a global actor or a macro, and a word of the compiler otherwise.
    override func visit(_ node: AttributeSyntax) -> SyntaxVisitorContinueKind {
        let name = node.attributeName.name ?? ""
        
        return name.first?.isLowercase == true || compilerAttributes.contains(name) ? .skipChildren : .visitChildren
    }
    
    /// A name in an expression is taken for a type's where it begins with a capital and is not a member's.
    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        if
            let name = node.baseName.identifier?.name, name.first?.isUppercase == true,
            node.baseName.previousToken(viewMode: .sourceAccurate)?.tokenKind != .period
        {
            written.insert(name)
        }
        
        return .visitChildren
    }
    
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func declare(_ name: TokenSyntax) -> SyntaxVisitorContinueKind {
        declared.insert(name.name)
        
        return .visitChildren
    }
}
