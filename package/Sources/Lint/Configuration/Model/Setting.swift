//
//  Setting.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a configuration says of one rule.
public enum Setting: Sendable {
    /// It judges as the style has it.
    case enabled
    /// It judges with these values.
    case values(any Rule)
    /// It judges nothing.
    case disabled(reason: String)
    
    // MARK: - Property
    /// The keys that say whether a rule is enabled, which no value of a rule has.
    static let reservedKeys = ["enabled", "reason"]
    
    // MARK: - Initializer
    /// The setting that `value` writes for `rule` under `path`, in a configuration in `folder`.
    init(_ value: Value, of rule: any Rule.Type, at path: [ValueKey], in folder: Path) throws(ValueError) {
        let key = ValueKey.path(path)
        guard case let .table(entries) = value else {
            throw .invalidValue(key: key, reason: "it is a table and not \(value.type)")
        }
        guard !Self.reservedKeys.contains(where: entries.keys.contains) else {
            try self.init(ValueTable(value, at: key, keys: Set(Self.reservedKeys)), of: rule)
            return
        }
        
        let decoder = ValueDecoder(value, at: path, in: folder)
        let values = try decoder.decode(rule)
        guard decoder.properties[key] != nil else {
            throw .invalidValue(key: key, reason: "the rule has no values")
        }
        
        self = .values(values)
    }
    
    /// The setting of a table that says whether `rule` is enabled.
    private init(_ table: ValueTable, of rule: any Rule.Type) throws(ValueError) {
        guard try table.boolean("enabled") else {
            self = .disabled(reason: try table.reason("reason"))
            return
        }
        guard table["reason"] == nil else {
            throw .invalidValue(key: table.path(of: "reason"), reason: "only a disabled rule has one")
        }
        guard rule.standard != nil else {
            throw .invalidValue(
                key: table.path(of: "enabled"),
                reason: "the rule has no standard; give its values"
            )
        }
        
        self = .enabled
    }
    
    // MARK: - Public
    /// The setting of the rule `name` as a configuration in `folder` writes it.
    public func text(of name: RuleName, in folder: Path = .root) -> String {
        let lines = switch self {
        case .enabled:
            ["enabled = true"]
        
        case let .disabled(reason):
            ["enabled = false", "reason = \(Value.string(reason).text)"]
        
        case let .values(rule):
            ((try? ValueEncoder(in: folder).table(of: rule)) ?? [:])
                .sorted { $0.key < $1.key }
                .map { "\($0.key) = \($0.value.text)" }
        }
        
        return (["[rules.\(name)]"] + lines).joined(separator: "\n")
    }
    
    // MARK: - Private
}
