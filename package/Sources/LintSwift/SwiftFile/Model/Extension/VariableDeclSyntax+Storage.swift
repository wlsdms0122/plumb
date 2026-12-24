//
//  VariableDeclSyntax+Storage.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension VariableDeclSyntax {
    /// The bindings that hold a value, observed or not. One that is computed, or asked for by a protocol, holds none.
    public var storedBindings: [PatternBindingSyntax] {
        bindings.filter { binding in
            switch binding.accessorBlock?.accessors {
            case nil:
                true
                
            case let .accessors(accessors):
                accessors.allSatisfy { accessor in
                    [.keyword(.willSet), .keyword(.didSet)].contains(accessor.accessorSpecifier.tokenKind)
                }
                
            case .getter:
                false
            }
        }
    }
}
