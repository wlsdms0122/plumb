//
//  SettingTable.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// The settings that the configurations of a repository give its rules.
public struct SettingTable: Sendable {
    // MARK: - Property
    /// Those of each rule, the one of an inner folder before that of a folder around it.
    private let entries: [RuleName: [SettingEntry]]
    
    // MARK: - Initializer
    public init(_ entries: [SettingEntry]) {
        self.entries = Dictionary(grouping: entries, by: \.rule).mapValues { entries in
            entries.sorted { $0.folder.names.count > $1.folder.names.count }
        }
    }
    
    // MARK: - Public
    /// Every one of `rule`.
    public func entries(of rule: RuleName) -> [SettingEntry] {
        entries[rule] ?? []
    }
    
    /// The one in force for `rule` at `place`, or none where no configuration sets the rule there.
    func entry(of rule: RuleName, at place: Place) -> SettingEntry? {
        entries(of: rule).first { place.isUnder($0.folder) }
    }
    
    func isDisabled(_ rule: RuleName, at place: Place) -> Bool {
        guard case .disabled = entry(of: rule, at: place)?.setting else { return false }
        
        return true
    }
    
    /// The values that are given to `rule`, by the folder of the configuration that gives them.
    func values(of rule: RuleName) -> [Path: SettingDocument] {
        Dictionary(uniqueKeysWithValues: entries(of: rule).compactMap { entry in
            guard case let .values(values) = entry.setting else { return nil }
            
            return (entry.folder, values)
        })
    }
    
    // MARK: - Private
}
