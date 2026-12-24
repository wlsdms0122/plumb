//
//  Linter.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Holds a repository to a style, as the configurations in it have it.
public struct Linter: Sendable {
    /// What one rule came to.
    private struct Outcome {
        let judgement: Judgement
        let diagnostics: [Diagnostic]
        /// The exceptions that hid a finding.
        let used: Set<ExceptionPlace>
        let failures: [ReadFailure]
    }
    
    /// An exception by where it is written.
    private struct ExceptionPlace: Hashable {
        let configuration: Path
        let index: Int
    }
    
    // MARK: - Property
    public let style: Style
    
    // MARK: - Initializer
    public init(style: Style) throws(StyleError) {
        try StyleValidator().validate(style)
        self.style = style
    }
    
    // MARK: - Public
    /// What there is to say of the repository that holds `contents`. It throws where the working tree or a
    /// configuration does not read, or a rule gives a fix that is none.
    public func report(on contents: ContentSet) throws -> Report {
        let tree = try contents.content(WorkingTree.self)
        let configurations = try ConfigurationTree(of: tree, style: style)
        let kept = tree.removing(configurations.ignored)
        let repository = Repository(
            contents.replacing(kept),
            sourceRoots: configurations.sourceRoots,
            languages: style.languages
        )
        
        let outcomes = try style.rules.map { try judge($0, in: repository, as: configurations) }
        
        return Report(
            diagnostics: outcomes.flatMap(\.diagnostics),
            unused: unusedEntries(of: configurations, in: tree, outcomes: outcomes),
            unread: kept.failures + outcomes.flatMap(\.failures),
            unrooted: kept.paths.filter { repository.isSource($0) && repository.sourceRoot(of: $0) == nil },
            ignored: configurations.ignored.count,
            judgements: outcomes.map(\.judgement)
        )
    }
    
    // MARK: - Private
    private func judge<R: Rule>(
        _ type: R.Type,
        in repository: Repository,
        as configurations: ConfigurationTree
    ) throws -> Outcome {
        let description = type.description
        let standard = type.standard
        var valued: [Path: R] = [:]
        for (folder, values) in configurations.settings.values(of: description.name) {
            valued[folder] = try values.rule(type, named: description.name, in: folder)
        }
        
        // The subjects are read whether or not the rule is in force anywhere.
        let result = repository.read(R.Input.self)
        var judged = 0
        var findings: [Finding] = []
        for subject in result.subjects {
            let entry = configurations.settings.entry(of: description.name, at: subject.place)
            let rule: R? = switch entry?.setting {
            case nil, .enabled: standard
            case .values: entry.flatMap { valued[$0.folder] }
            case .disabled: nil
            }
            guard let rule else { continue }
            
            let found = rule.findings(in: subject)
            for finding in found {
                try validate(finding, of: description.name, at: subject.place, in: repository)
            }
            judged += 1
            findings += found
        }
        
        var used: Set<ExceptionPlace> = []
        let shown = findings.filter { finding in
            let hiding = exceptions(of: description.name, hiding: finding, in: repository, as: configurations)
            used.formUnion(hiding)
            
            return hiding.isEmpty
        }
        
        return Outcome(
            judgement: Judgement(
                rule: description.name,
                read: result.subjects.count,
                judged: judged,
                hidden: findings.count - shown.count
            ),
            diagnostics: shown.map { Diagnostic($0, of: description) },
            used: used,
            failures: result.failures
        )
    }
    
    /// Throws where `finding` has a fix that does not edit the one file its subject, at `place`, is.
    private func validate(
        _ finding: Finding,
        of rule: RuleName,
        at place: Place,
        in repository: Repository
    ) throws(LinterError) {
        guard let edits = finding.fix?.edits else { return }
        
        let reason: String? = if edits.isEmpty {
            "it has no edits"
        } else if let stray = edits.first(where: { .path($0.path) != place }) {
            "it edits \(stray.path) and not the file it is about"
        } else if file(at: place, in: repository).map({ file in edits.allSatisfy { $0.isWithin(file) } }) != true {
            "it edits what the file does not have"
        } else if zip(edits, edits.dropFirst()).contains(where: { $0.touches($1) }) {
            "two of its edits touch"
        } else {
            nil
        }
        if let reason {
            throw .invalidFix(rule: rule, location: finding.location, reason: reason)
        }
    }
    
    private func file(at place: Place, in repository: Repository) -> File? {
        guard case let .path(path) = place else { return nil }
        
        return try? repository.content(WorkingTree.self).file(at: path)
    }
    
    private func exceptions(
        of rule: RuleName,
        hiding finding: Finding,
        in repository: Repository,
        as configurations: ConfigurationTree
    ) -> [ExceptionPlace] {
        let place = finding.location.place
        
        return configurations.configurations.flatMap { configuration in
            configuration.exceptions.enumerated()
                .filter { _, exception in
                    exception.rule == rule
                        && exception.pattern.matches(place, from: configuration.folder)
                        && (exception.text == nil || exception.text == text(at: finding.location, in: repository))
                }
                .map { ExceptionPlace(configuration: configuration.path, index: $0.offset) }
        }
    }
    
    /// The line at `location` without the white space at its ends, or none where there is no line.
    private func text(at location: Location, in repository: Repository) -> String? {
        guard
            let line = location.line,
            let text = file(at: location.place, in: repository)?.lines.dropFirst(line - 1).first
        else { return nil }
        
        let start = text.drop { $0.isWhiteSpace }
        
        return start.lastIndex { !$0.isWhiteSpace }.map { String(start[...$0]) } ?? ""
    }
    
    /// What the configurations say that nothing answers to, in the order it is written.
    private func unusedEntries(
        of configurations: ConfigurationTree,
        in tree: WorkingTree,
        outcomes: [Outcome]
    ) -> [UnusedEntry] {
        let used = Set(outcomes.flatMap(\.used))
        // What an exception of such a rule hides may be in what was not read.
        let unfinished = Set(outcomes.filter { !$0.failures.isEmpty }.map(\.judgement.rule))
        
        return configurations.configurations.flatMap { configuration in
            let patterns = configuration.ignored.filter { pattern in
                !tree.paths.contains { pattern.matches(.path($0), from: configuration.folder) }
            }
            let exceptions = configuration.exceptions.enumerated().filter { index, exception in
                !used.contains(ExceptionPlace(configuration: configuration.path, index: index))
                    && !unfinished.contains(exception.rule)
            }
            
            return patterns.map { UnusedEntry(configuration: configuration.path, ignoring: $0) }
                + exceptions.map { UnusedEntry(configuration: configuration.path, excepting: $0.element) }
        }
    }
}
