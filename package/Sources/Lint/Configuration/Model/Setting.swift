//
//  Setting.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a configuration says of one rule.
public enum Setting: Sendable {
    /// It judges as the style has it.
    case standard
    /// It judges with these values.
    case values(any Rule)
    /// It judges nothing.
    case off(reason: String)
    
    // MARK: - Property
    // MARK: - Initializer
    /// The setting that `value` writes for `rule` under `path`, in a configuration in `folder`.
    init(_ value: Value, of rule: any Rule.Type, at path: [ValueKey], in folder: Path) throws(ValueError) {
        let key = ValueKey.path(path)
        switch value {
        case .string("standard"):
            guard rule.standard != nil else {
                throw .invalidValue(key: key, reason: "the rule has no standard; give its values")
            }
            
            self = .standard
            
        case let .table(entries) where entries["off"] != nil:
            self = .off(reason: try ValueTable(value, at: key, keys: ["off"]).reason("off"))
            
        case .table:
            let decoder = ValueDecoder(value, at: path, in: folder)
            let values = try decoder.decode(rule)
            guard decoder.properties[key] != nil else {
                throw .invalidValue(key: key, reason: "the rule has no values")
            }
            
            self = .values(values)
            
        default:
            throw .invalidValue(key: key, reason: "it is \"standard\", a table of values or a table of `off`")
        }
    }
    
    // MARK: - Public
    /// The setting of the rule `name` as a configuration in `folder` writes it.
    public func text(of name: RuleName, in folder: Path = .root) -> String {
        switch self {
        case .standard:
            return "[rules]\n\(name) = \(Value.string("standard").text)"
            
        case let .off(reason):
            return "[rules.\(name)]\noff = \(Value.string(reason).text)"
            
        case let .values(rule):
            let entries = (try? ValueEncoder(in: folder).table(of: rule)) ?? [:]
            let lines = entries.sorted { $0.key < $1.key }.map { "\($0.key) = \($0.value.text)" }
            
            return (["[rules.\(name)]"] + lines).joined(separator: "\n")
        }
    }
    
    // MARK: - Private
}
