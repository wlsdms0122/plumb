//
//  SourceName.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// What the name of a source file says is in it: `Page.swift` a type, `Page.Width+Literal.swift` an extension of one.
struct SourceName {
    // MARK: - Property
    /// The name of the type, after those of the types around it: `Page.Width`.
    let type: String
    /// What an extension adds to the type: `Literal`. A file of a type has none.
    let feature: String?
    
    /// The type at the top of a file that `type` is, or is in: `Page` for `Page.Width`.
    var outerType: String { String(type.prefix { $0 != "." }) }
    var isExtension: Bool { feature != nil }
    
    // MARK: - Initializer
    init(_ path: Path) {
        let name = path.fileExtension.map { String(path.name.dropLast($0.count + 1)) } ?? path.name
        let parts = name.split(separator: "+", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
        self.type = parts.first ?? name
        self.feature = parts.count > 1 ? parts[1] : nil
    }
    
    // MARK: - Public
    /// Whether it names `type`, or one that `type` is in: that of `Element.Frame` may leave out a part or the period.
    func isNaming(_ name: String) -> Bool {
        name == type || name.hasPrefix("\(type).") || name.hasSuffix(".\(type)")
            || name.filter { $0 != "." } == type
    }
    
    // MARK: - Private
}
