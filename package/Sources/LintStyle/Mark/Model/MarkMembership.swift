//
//  MarkMembership.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import LintSwift

/// The marks that a member of a type can stand under. Where there are several, only its author knows which.
struct MarkMembership {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    /// The marks whose names `member` does not belie, or none for one that no mark is for, such as a case or a type.
    func marks(for member: SwiftMember) -> Set<MarkName>? {
        let isPrivate = member.modifiers.isPrivate
        let access: Set<MarkName> = isPrivate ? [.private] : [.lifecycle, .public]
        // What makes an instance may be a function of the type.
        let making: Set<MarkName> = member.modifiers.isStatic ? [.initializer] : []
        
        switch member.kind {
        case .storedProperty where !member.modifiers.isStatic:
            return isPrivate ? [.property, .private] : [.property]
            
        case .storedProperty, .computedProperty:
            return access.union([.property])
            
        case .initializer:
            return isPrivate ? [.initializer, .private] : [.initializer]
            
        case .function where member.isTest:
            return [.test]
            
        case .function, .subscript:
            return access.union(making)
            
        case .deinitializer, .case, .type, .typeAlias, .other:
            return nil
        }
    }
    
    /// Those that `member` is put under where it has no mark yet: a stored property and an initializer have one of
    /// their own.
    func usualMarks(for member: SwiftMember) -> Set<MarkName>? {
        switch member.kind {
        case .storedProperty where !member.modifiers.isStatic: [.property]
        case .initializer: [.initializer]
        default: marks(for: member)
        }
    }
    
    // MARK: - Private
}
