//
//  JudgeAnswer.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// What a repository comes to by the rules of a plugin.
struct JudgeAnswer: Codable {
    struct ResultObject: Codable {
        let rule: RuleName
        let read: WholeNumber
        let judged: WholeNumber
        let findings: [FindingObject]
        let unread: [ReadFailureObject]
    }
    
    struct FindingObject: Codable {
        let place: Place
        let line: WholeNumber?
        let message: String
        let fix: FixObject?
    }
    
    // MARK: - Property
    let rules: [ResultObject]
    let unrooted: [Path]
    
    // MARK: - Initializer
    /// `result` is what was judged on `tree`.
    init(_ result: RuleSourceResult, on tree: WorkingTree) {
        var offsets: [Path: ScalarOffsetTable] = [:]
        var rules: [ResultObject] = []
        for result in result.rules {
            let findings = result.findings.map { finding in
                FindingObject(
                    place: finding.location.place,
                    line: finding.location.line.map(WholeNumber.init),
                    message: finding.message,
                    fix: finding.fix.flatMap { fix in
                        fix.edits.first.flatMap { Self.offsets(at: $0.path, in: tree, known: &offsets) }
                            .flatMap { FixObject(fix, in: $0) }
                    }
                )
            }
            rules.append(ResultObject(
                rule: result.rule.name,
                read: WholeNumber(result.read),
                judged: WholeNumber(result.judged),
                findings: findings,
                unread: result.failures.map { ReadFailureObject($0) }
            ))
        }
        
        self.rules = rules
        self.unrooted = result.unrooted
    }
    
    // MARK: - Public
    /// What it says of `repository`, where it has one result for each of `declarations` and each finding is one.
    func result(of declarations: [RuleDeclaration], on repository: Repository) throws -> RuleSourceResult {
        let tree = try repository.content(WorkingTree.self)
        if let stray = unrooted.first(where: { !tree.holds($0) }) {
            throw ExchangeError.invalidValue(key: "unrooted", reason: "there is no file `\(stray)`")
        }
        if let stray = rules.first(where: { result in !declarations.contains { $0.name == result.rule } }) {
            throw ExchangeError.invalidValue(key: "rules", reason: "`\(stray.rule)` is not described")
        }
        
        let results = Dictionary(grouping: rules, by: \.rule)
        var offsets: [Path: ScalarOffsetTable] = [:]
        
        return RuleSourceResult(
            rules: try declarations.map { declaration in
                guard let result = results[declaration.name]?.first else {
                    throw ExchangeError.invalidValue(key: "rules", reason: "`\(declaration.name)` is missing")
                }
                guard results[declaration.name]?.count == 1 else {
                    throw ExchangeError.invalidValue(key: "rules", reason: "`\(declaration.name)` is there twice")
                }
                
                return try RuleResult(
                    of: declaration,
                    read: result.read.value,
                    judged: result.judged.value,
                    findings: try result.findings.map { finding in
                        try self.finding(finding, of: declaration.name, in: tree, known: &offsets)
                    },
                    failures: result.unread.map(\.failure),
                    in: repository
                )
            },
            unrooted: unrooted
        )
    }
    
    // MARK: - Private
    /// None where the file at `path` has no text.
    private static func offsets(
        at path: Path,
        in tree: WorkingTree,
        known: inout [Path: ScalarOffsetTable]
    ) -> ScalarOffsetTable? {
        if let table = known[path] {
            return table
        }
        
        let table = (try? tree.file(at: path))?.text.map { ScalarOffsetTable($0) }
        known[path] = table
        
        return table
    }
    
    private func finding(
        _ object: FindingObject,
        of rule: RuleName,
        in tree: WorkingTree,
        known: inout [Path: ScalarOffsetTable]
    ) throws(FindingError) -> Finding {
        let location = Location(object.place, line: object.line?.value)
        guard let fix = object.fix else { return Finding(location, object.message) }
        guard let made = Self.offsets(at: fix.path, in: tree, known: &known).flatMap(fix.fix) else {
            throw .invalidFix(rule: rule, location: location, reason: "it edits what the file does not have")
        }
        
        return Finding(location, object.message, fix: made)
    }
}
