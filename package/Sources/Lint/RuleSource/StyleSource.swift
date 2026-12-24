//
//  StyleSource.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// The rules of a style, as a configuration can speak to them.
public struct StyleSource: RuleSource {
    // MARK: - Property
    public let declarations: [RuleDeclaration]
    private let rules: [any Rule.Type]
    
    public var name: RuleName? { nil }
    
    // MARK: - Initializer
    /// Throws where the list of rules and languages is no style.
    public init(_ style: Style) throws(StyleError) {
        var names: Set<RuleName> = []
        var declarations: [RuleDeclaration] = []
        for rule in style.rules {
            let name = rule.description.name
            guard name.isValid else { throw .invalidRuleName(name) }
            guard names.insert(name).inserted else { throw .duplicateRule(name) }
            
            declarations.append(try RuleDeclaration(rule))
        }
        
        var extensions: Set<String> = []
        for name in style.languages.flatMap({ $0.extensions.sorted() }) where !extensions.insert(name).inserted {
            throw .duplicateExtension(name)
        }
        
        self.declarations = declarations
        self.rules = style.rules
    }
    
    // MARK: - Public
    public func refusals(of settings: SettingTable) -> [SettingRefusal] {
        rules.flatMap { refusals(by: $0, of: settings) }
    }
    
    /// The languages that `repository` reads its files in are those of the style.
    public func judge(_ repository: Repository, by settings: SettingTable) throws -> RuleSourceResult {
        var results: [RuleResult] = []
        for (rule, declaration) in zip(rules, declarations) {
            results.append(try judge(rule, as: declaration, in: repository, by: settings))
        }
        
        let tree = try repository.content(WorkingTree.self)
        
        return RuleSourceResult(rules: results, unrooted: repository.unrooted(in: tree))
    }
    
    // MARK: - Private
    private func refusals(by rule: any Rule.Type, of settings: SettingTable) -> [SettingRefusal] {
        let name = rule.description.name
        
        return settings.values(of: name).compactMap { folder, values -> SettingRefusal? in
            do throws(ValueError) {
                _ = try values.rule(rule, named: name, in: folder)
                
                return nil
            } catch {
                return SettingRefusal(rule: name, folder: folder, reason: error.description)
            }
        }
    }
    
    private func judge<R: Rule>(
        _ type: R.Type,
        as declaration: RuleDeclaration,
        in repository: Repository,
        by settings: SettingTable
    ) throws -> RuleResult {
        let standard = type.standard
        var valued: [Path: R] = [:]
        for (folder, values) in settings.values(of: declaration.name) {
            valued[folder] = try values.rule(type, named: declaration.name, in: folder)
        }
        
        // The subjects are read whether or not the rule is in force anywhere.
        let result = repository.read(R.Input.self)
        var judged = 0
        var findings: [Finding] = []
        for subject in result.subjects {
            let entry = settings.entry(of: declaration.name, at: subject.place)
            let rule: R? = switch entry?.setting {
            case nil, .enabled: standard
            case .values: entry.flatMap { valued[$0.folder] }
            case .disabled: nil
            }
            guard let rule else { continue }
            
            let found = rule.findings(in: subject)
            for finding in found {
                try validate(finding, of: declaration.name, at: subject.place)
            }
            judged += 1
            findings += found
        }
        
        return try RuleResult(
            of: declaration,
            read: result.subjects.count,
            judged: judged,
            findings: findings,
            failures: result.failures,
            in: repository
        )
    }
    
    /// Throws where `finding` has a fix of another file than the one its subject, at `place`, is.
    private func validate(_ finding: Finding, of rule: RuleName, at place: Place) throws(FindingError) {
        guard let stray = finding.fix?.edits.first(where: { .path($0.path) != place }) else { return }
        
        throw .invalidFix(
            rule: rule,
            location: finding.location,
            reason: "it edits \(stray.path) and not the file it is about"
        )
    }
}
