//
//  TestSectionName.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

/// The parts of a test, in their order.
enum TestSectionName: String, CaseIterable {
    case given = "Given"
    case when = "When"
    case then = "Then"
    
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    /// The sections that a comment with `text` opens: one in `Given: a page`, two in `When / Then`, and none in
    /// `The page`.
    static func names(openedBy text: String) -> [TestSectionName] {
        var names: [TestSectionName] = []
        var rest = text[...]
        while let name = allCases.first(where: { rest.prefix(while: \.isLetter) == $0.rawValue }) {
            names.append(name)
            rest = rest.dropFirst(name.rawValue.count).drop { $0.isWhitespace || ",/&+".contains($0) }
            if rest.hasPrefix("and ") {
                rest = rest.dropFirst("and ".count)
            }
        }
        
        return names
    }
    
    // MARK: - Private
}
