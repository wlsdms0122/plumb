//
//  Report.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What the rules of a run have to say of a repository, and what their silence about the rest is worth.
public struct Report: Sendable {
    // MARK: - Property
    /// By place and line, then by rule and message.
    public let diagnostics: [Diagnostic]
    /// What a configuration says that nothing in the repository answers to, by configuration and then as written.
    public let unused: [UnusedEntry]
    public let unread: [ReadFailure]
    /// The source files in no source root. No rule on how folders are arranged looks at them.
    public let unrooted: [Path]
    /// How many files were passed over.
    public let ignored: Int
    /// One for each rule of the run, by name.
    public let judgements: [Judgement]
    
    /// Whether something is certainly wrong, in the repository or in what it says of itself.
    public var hasErrors: Bool {
        !unused.isEmpty || diagnostics.contains { $0.severity == .error }
    }
    
    // MARK: - Initializer
    init(
        diagnostics: [Diagnostic],
        unused: [UnusedEntry],
        unread: [ReadFailure],
        unrooted: [Path],
        ignored: Int,
        judgements: [Judgement]
    ) {
        self.diagnostics = diagnostics.sorted()
        self.unused = unused
        self.unread = Set(unread).sorted()
        self.unrooted = Set(unrooted).sorted()
        self.ignored = ignored
        self.judgements = judgements.sorted { $0.rule < $1.rule }
    }
    
    // MARK: - Public
    /// The report with only those of its places that are under one of `paths`, or whole where there are none. What is
    /// unread, how much is ignored and what was judged stay as they are: what is missing at a place may rest on
    /// something elsewhere.
    public func narrowed(to paths: [Path]) -> Report {
        guard !paths.isEmpty else { return self }
        
        return Report(
            diagnostics: diagnostics.filter { diagnostic in paths.contains(where: diagnostic.location.place.isUnder) },
            unused: unused.filter { entry in paths.contains(where: entry.configuration.isUnder) },
            unread: unread,
            unrooted: unrooted.filter { path in paths.contains(where: path.isUnder) },
            ignored: ignored,
            judgements: judgements
        )
    }
    
    // MARK: - Private
}
