//
//  MarkUse.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import LintSwift

/// Whether a type is written with marks.
enum MarkUse {
    case expected
    /// The reason goes on from the name of the type: `is a protocol`.
    case needless(reason: String)
    /// The style leaves it to whoever writes the type.
    case open
    
    // MARK: - Property
    var isNeedless: Bool {
        guard case .needless = self else { return false }
        
        return true
    }
    
    // MARK: - Initializer
    init(of type: SwiftType) {
        switch type.kind {
        case .struct, .class, .actor:
            self = .expected
            
        case .protocol:
            self = .needless(reason: "is a protocol")
            
        case .enum:
            self.init(ofEnumWith: type.ownMembers)
        }
    }
    
    private init(ofEnumWith members: [SwiftMember]) {
        let declaring: Set<SwiftMember.Kind> = [.case, .type, .typeAlias, .other]
        let working = members.filter { !declaring.contains($0.kind) }
        guard !members.contains(where: { $0.kind == .other }) else {
            self = .open
            return
        }
        guard !members.contains(where: { $0.kind == .case }) else {
            let isCasesAlone = members.allSatisfy { $0.kind == .case }
            self = isCasesAlone ? .needless(reason: "has cases alone") : working.isEmpty ? .open : .expected
            return
        }
        guard working.allSatisfy(\.modifiers.isStatic) else {
            self = .expected
            return
        }
        
        let properties: Set<SwiftMember.Kind> = [.storedProperty, .computedProperty]
        let isOfOneKind = Set(working.map { properties.contains($0.kind) }).count < 2
        let isOfOneAccess = Set(working.map(\.modifiers.isPrivate)).count < 2
        self = isOfOneKind && isOfOneAccess ? .needless(reason: "is a namespace of one kind of member") : .open
    }
    
    // MARK: - Public
    // MARK: - Private
}
