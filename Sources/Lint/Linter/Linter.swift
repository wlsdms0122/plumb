//
//  Linter.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Holds a repository to a style and to the rules of plugins, as the configurations in it have them.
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
    
    /// An exception, read to be held against findings.
    private struct ExceptionMatcher {
        let place: ExceptionPlace
        let pattern: Pattern
        let expression: LineExpression?
    }
    
    // MARK: - Property
    private let languages: [any Language]
    /// Those there are whatever a repository holds.
    private let sources: [any RuleSource]
    
    /// The rules there are whatever a repository holds.
    public var declarations: [RuleDeclaration] { sources.flatMap(\.declarations) }
    
    // MARK: - Initializer
    /// Throws where `style` is none, two of `plugins` have one name, or two rules have.
    public init(style: Style, plugins: [any RuleSource] = []) throws {
        var names: Set<RuleName> = []
        if let name = plugins.compactMap(\.name).first(where: { !names.insert($0).inserted }) {
            throw RuleSourceError.duplicateName(name)
        }
        
        let sources = [try StyleSource(style)] + plugins
        var rules: Set<RuleName> = []
        if let rule = sources.flatMap(\.declarations).map(\.name).first(where: { !rules.insert($0).inserted }) {
            throw RuleSourceError.duplicateRule(rule)
        }
        
        self.languages = style.languages
        self.sources = sources
    }
    
    // MARK: - Public
    /// The configurations in `tree`, which has every file, those to pass over included.
    public func configurations(in tree: WorkingTree) throws -> ConfigurationTree {
        try ConfigurationTree(of: tree, sources: sources)
    }
    
    /// What there is to say of the repository that holds `contents`. It throws where the working tree or a
    /// configuration does not read, or a rule gives a finding or a fix that is none.
    public func report(on contents: ContentSet) throws -> Report {
        let tree = try contents.content(WorkingTree.self)
        let configurations = try configurations(in: tree)
        let kept = tree.removing(configurations.ignored)
        let repository = Repository(
            contents.replacing(kept),
            sourceRoots: configurations.sourceRoots,
            languages: languages
        )
        
        let results = try configurations.sources.map { source in
            try source.judge(repository, by: configurations.settings)
        }
        let outcomes = try results.flatMap(\.rules).map { try outcome(of: $0, in: repository, as: configurations) }
        
        return Report(
            diagnostics: outcomes.flatMap(\.diagnostics),
            unused: unusedEntries(of: configurations, in: tree, outcomes: outcomes),
            unread: kept.failures + results.flatMap(\.unread) + outcomes.flatMap(\.failures),
            unrooted: results.flatMap(\.unrooted),
            ignored: configurations.ignored.count,
            judgements: outcomes.map(\.judgement)
        )
    }
    
    // MARK: - Private
    /// What is left of `result` when the exceptions have hidden what they do.
    private func outcome(
        of result: RuleResult,
        in repository: Repository,
        as configurations: ConfigurationTree
    ) throws -> Outcome {
        let exceptions = try exceptions(of: result.rule.name, in: configurations)
        var used: Set<ExceptionPlace> = []
        let shown = result.findings.filter { finding in
            let hiding = exceptions.filter { hides($0, finding, in: repository) }
            used.formUnion(hiding.map(\.place))
            
            return hiding.isEmpty
        }
        
        return Outcome(
            judgement: Judgement(
                rule: result.rule.name,
                read: result.read,
                judged: result.judged,
                hidden: result.findings.count - shown.count
            ),
            diagnostics: shown.map { Diagnostic($0, of: result.rule) },
            used: used,
            failures: result.failures
        )
    }
    
    private func file(at place: Place, in repository: Repository) -> File? {
        guard case let .path(path) = place else { return nil }
        
        return try? repository.content(WorkingTree.self).file(at: path)
    }
    
    private func exceptions(
        of rule: RuleName,
        in configurations: ConfigurationTree
    ) throws -> [ExceptionMatcher] {
        try configurations.configurations.flatMap { configuration in
            try configuration.exceptions.enumerated().filter { $0.element.rule == rule }.map { index, exception in
                ExceptionMatcher(
                    place: ExceptionPlace(configuration: configuration.path, index: index),
                    pattern: exception.pattern,
                    expression: try exception.expression.map { try LineExpression($0) }
                )
            }
        }
    }
    
    private func hides(_ exception: ExceptionMatcher, _ finding: Finding, in repository: Repository) -> Bool {
        let folder = exception.place.configuration.parent ?? .root
        guard exception.pattern.matches(finding.location.place, from: folder) else { return false }
        guard let expression = exception.expression else { return true }
        
        return line(at: finding.location, in: repository).map(expression.matches) ?? false
    }
    
    /// The line at `location`, or none where there is no line.
    private func line(at location: Location, in repository: Repository) -> Substring? {
        location.line.flatMap { file(at: location.place, in: repository)?.lines.dropFirst($0 - 1).first }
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
