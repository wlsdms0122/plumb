//
//  SettingForm.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The values a configuration may give one rule, by the keys they are written under.
public struct SettingForm: Sendable {
    // MARK: - Property
    /// In their order.
    public let keys: [String]
    /// What the standard gives under each key, as TOML writes it. Nothing where the rule has no standard.
    public let standard: [String: String]
    /// Whether the rule judges where no configuration gives it values.
    public let hasStandard: Bool
    
    // MARK: - Initializer
    /// That of a rule without values.
    public init() {
        keys = []
        standard = [:]
        hasStandard = true
    }
    
    /// That of the rule `name`, with what the standard gives each of its values, as TOML writes it. A rule with values
    /// and no standard has nothing there.
    public init(values: [(key: String, standard: String?)], of name: RuleName) throws(StyleError) {
        var keys: Set<String> = []
        var standard: [String: String] = [:]
        for (key, text) in values {
            guard ValueKey.isValid(key) else { throw .invalidKey(rule: name, key: key) }
            guard !Setting.reservedKeys.contains(key) else { throw .reservedKey(rule: name, key: key) }
            guard keys.insert(key).inserted else { throw .duplicateKey(rule: name, key: key) }
            
            guard let text else { continue }
            guard let value = Self.value(text, under: key) else { throw .invalidStandard(rule: name, key: key) }
            
            standard[key] = value.text
        }
        if !standard.isEmpty, let key = keys.subtracting(standard.keys).min() {
            throw .invalidStandard(rule: name, key: key)
        }
        
        self.keys = keys.sorted()
        self.standard = standard
        self.hasStandard = keys.isEmpty || !standard.isEmpty
    }
    
    public init(of rule: any Rule.Type) throws(StyleError) {
        let name = rule.description.name
        let (properties, standard) = Self.properties(of: rule)
        
        var keys: Set<String> = []
        for (path, names) in properties.sorted(by: { $0.key < $1.key }) {
            var known: Set<String> = []
            for property in names {
                guard let key = ValueKey(property: property)?.stringValue else {
                    throw .propertyWithoutKey(rule: name, property: property)
                }
                guard known.insert(key).inserted else { throw .duplicateKey(rule: name, key: key) }
            }
            if path.isEmpty {
                keys = known
            }
        }
        if let key = Setting.reservedKeys.first(where: keys.contains) {
            throw .reservedKey(rule: name, key: key)
        }
        
        self.keys = keys.sorted()
        self.standard = standard.mapValues(\.text)
        self.hasStandard = rule.standard != nil
    }
    
    // MARK: - Public
    // MARK: - Private
    /// The value of a rule that `text` is where it stands after `key` and a `=`.
    private static func value(_ text: String, under key: String) -> Value? {
        guard
            case let .table(entries) = try? ValueParser().parse("\(key) = \(text)"),
            entries.count == 1,
            let value = entries[key],
            value.momentKey(under: key) == nil
        else { return nil }
        
        return value
    }
    
    /// The names of the properties of `rule` by the path of the table each is in, and what the standard has in them.
    ///
    /// A rule without a standard has none to look at, so its names are those it asks for when it is made from the
    /// values in its examples.
    private static func properties(
        of rule: any Rule.Type
    ) -> (names: [String: [String]], standard: [String: Value]) {
        if let standard = rule.standard {
            let encoder = ValueEncoder(in: .root)
            let values = try? encoder.table(of: standard)
            
            return (encoder.properties, values ?? [:])
        }
        
        var properties: [String: [String]] = [:]
        for example in rule.description.examples {
            guard
                let text = example.configuration,
                case let .table(document) = try? ValueParser().parse(text),
                case let .table(rules) = document["rules"],
                let values = rules[rule.description.name.text]
            else { continue }
            
            let decoder = ValueDecoder(values, at: [], in: .root)
            _ = try? decoder.decode(rule)
            properties.merge(decoder.properties) { known, names in known + names.filter { !known.contains($0) } }
        }
        
        return (properties, [:])
    }
}
