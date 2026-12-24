//
//  Setting.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a configuration says of one rule.
public enum Setting: Hashable, Sendable {
    /// It judges as its standard has it.
    case enabled
    /// It judges with these values.
    case values(SettingDocument)
    /// It judges nothing.
    case disabled(reason: String)
    
    // MARK: - Property
    /// The keys that say whether a rule is enabled, which no value of a rule has.
    static let reservedKeys = ["enabled", "reason"]
    
    // MARK: - Initializer
    /// The setting that `value` writes under `key` for a rule with the values of `form`.
    init(_ value: Value, of form: SettingForm, at key: String) throws(ValueError) {
        guard case let .table(entries) = value else {
            throw .invalidValue(key: key, reason: "it is a table and not \(value.type)")
        }
        guard Self.reservedKeys.contains(where: entries.keys.contains) else {
            self = .values(try SettingDocument(value, of: form, at: key))
            return
        }
        
        try self.init(ValueTable(value, at: key, keys: Set(Self.reservedKeys)), of: form)
    }
    
    /// The setting of a table that says whether the rule is enabled.
    private init(_ table: ValueTable, of form: SettingForm) throws(ValueError) {
        guard try table.boolean("enabled") else {
            self = .disabled(reason: try table.reason("reason"))
            return
        }
        guard table["reason"] == nil else {
            throw .invalidValue(key: table.path(of: "reason"), reason: "only a disabled rule has one")
        }
        guard form.hasStandard else {
            throw .invalidValue(
                key: table.path(of: "enabled"),
                reason: "the rule has no standard; give its values"
            )
        }
        
        self = .enabled
    }
    
    // MARK: - Public
    /// The setting of the rule `name` as a configuration writes it.
    public func text(of name: RuleName) -> String {
        let text = switch self {
        case .enabled: "enabled = true"
        case let .disabled(reason): "enabled = false\nreason = \(Value.string(reason).text)"
        case let .values(values): values.text
        }
        
        return "[rules.\(name)]\n\(text)"
    }
    
    // MARK: - Private
}
