//
//  SettingDocument.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// The values that a configuration gives a rule, as it writes them. They have the keys of the rule and no other, and
/// whether the rule accepts them is not known until it is made from them.
public struct SettingDocument: Hashable, Sendable {
    // MARK: - Property
    private let table: [String: Value]
    
    /// A TOML document with a line for each key, in their order.
    public var text: String {
        table.sorted { $0.key < $1.key }.map { "\($0.key) = \($0.value.text)" }.joined(separator: "\n")
    }
    
    // MARK: - Initializer
    /// Those that `value` writes under `key` for a rule with the values of `form`.
    init(_ value: Value, of form: SettingForm, at key: String) throws(ValueError) {
        let entries = try ValueTable(value, at: key, keys: Set(form.keys))
        guard !form.keys.isEmpty else { throw .invalidValue(key: key, reason: "the rule has no values") }
        
        var table: [String: Value] = [:]
        for name in form.keys {
            guard let value = entries[name] else { throw .keyNotFound(entries.path(of: name)) }
            if let moment = value.moment {
                throw .invalidValue(key: entries.path(of: name), reason: "no value of a rule is a \(moment)")
            }
            
            table[name] = value
        }
        
        self.table = table
    }
    
    // MARK: - Public
    /// The rule `name` with these values, which are written in a configuration in `folder`.
    func rule<R: Rule>(_ type: R.Type, named name: RuleName, in folder: Path) throws(ValueError) -> R {
        let path = [ValueKey(stringValue: "rules"), ValueKey(stringValue: name.text)]
        
        return try ValueDecoder(.table(table), at: path, in: folder).decode(type)
    }
    
    // MARK: - Private
}
