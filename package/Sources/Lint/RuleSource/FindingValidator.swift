//
//  FindingValidator.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// Tells whether what a rule found is something a report can say of a working tree.
struct FindingValidator {
    // MARK: - Property
    private let tree: WorkingTree
    private lazy var folders = tree.folders
    /// How many lines each file has that was asked for.
    private var lineCounts: [Path: Int] = [:]
    
    // MARK: - Initializer
    init(tree: WorkingTree) {
        self.tree = tree
    }
    
    // MARK: - Public
    mutating func validate(_ finding: Finding, of rule: RuleDeclaration) throws(FindingError) {
        if let reason = fault(of: finding.location) {
            throw .invalidLocation(rule: rule.name, location: finding.location, reason: reason)
        }
        if let fix = finding.fix, let reason = fault(of: fix, by: rule) {
            throw .invalidFix(rule: rule.name, location: finding.location, reason: reason)
        }
    }
    
    // MARK: - Private
    private mutating func fault(of location: Location) -> String? {
        switch location.place {
        case .content where !Place.isContent(location.place.text):
            return "it is spelled as no place is"
        
        case let .path(path) where !tree.holds(path) && !folders.contains(path):
            return "nothing of the repository is there"
        
        case let .path(path):
            guard let line = location.line else { return nil }
            
            return line >= 1 && line <= lineCount(of: path) ? nil : "there is no such line"
        
        case .content:
            return location.line == nil ? nil : "there is no such line"
        }
    }
    
    private func fault(of fix: Fix, by rule: RuleDeclaration) -> String? {
        let edits = fix.edits
        guard rule.severity == .error else { return "the rule is a warning" }
        guard let path = edits.first?.path else { return "it has no edits" }
        guard edits.allSatisfy({ $0.path == path }) else { return "it edits more than one file" }
        guard let file = try? tree.file(at: path), edits.allSatisfy({ $0.isWithin(file) }) else {
            return "it edits what the file does not have"
        }
        
        return zip(edits, edits.dropFirst()).contains { $0.touches($1) } ? "two of its edits touch" : nil
    }
    
    /// None where nothing at `path` has lines.
    private mutating func lineCount(of path: Path) -> Int {
        if let known = lineCounts[path] {
            return known
        }
        
        let count = (try? tree.file(at: path))?.lines.count ?? 0
        lineCounts[path] = count
        
        return count
    }
}
