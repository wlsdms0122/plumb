//
//  StyleValidator.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Tells whether a list of rules and languages is a style that a configuration can speak to.
struct StyleValidator {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    func validate(_ style: Style) throws(StyleError) {
        var names: Set<RuleName> = []
        for rule in style.rules {
            let name = rule.description.name
            guard name.isValid else { throw .invalidRuleName(name) }
            guard names.insert(name).inserted else { throw .duplicateRule(name) }
            
            _ = try SettingForm(of: rule)
        }
        
        var extensions: Set<String> = []
        for name in style.languages.flatMap({ $0.extensions.sorted() }) where !extensions.insert(name).inserted {
            throw .duplicateExtension(name)
        }
    }
    
    // MARK: - Private
}
