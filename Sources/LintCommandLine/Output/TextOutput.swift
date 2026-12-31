//
//  TextOutput.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A line for each thing in a report, for a reader and for the tools that read `path:line: error: message`.
struct TextOutput: Output {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    func text(of report: Report) -> String {
        let lines = report.diagnostics.map { "\($0.location): \($0.severity.rawValue): \($0.message) [\($0.rule)]" }
            + report.unused.map { "\($0.configuration): unused: \(text(of: $0))" }
            + report.unread.map { "\($0.place): unread: \($0.reason)" }
            + report.unrooted.map { "\($0): unrooted" }
            + report.judgements.filter(isPartial).map { judgement in
                "\(judgement.rule): judged \(judgement.judged) of \(judgement.read), \(judgement.hidden) hidden"
            }
            + [total(of: report)]
        
        return lines.map { OutputLine($0).text }.joined()
    }
    
    // MARK: - Private
    private func text(of entry: UnusedEntry) -> String {
        guard let rule = entry.rule else { return "ignored \(entry.pattern)" }
        
        return "\(rule) at \(entry.pattern)" + (entry.expression.map { ": \($0)" } ?? "")
    }
    
    /// Whether the silence of a rule is worth less than it looks: it did not judge all of its kind, or had something
    /// hidden.
    private func isPartial(_ judgement: Judgement) -> Bool {
        judgement.judged < judgement.read || judgement.read == 0 || judgement.hidden > 0
    }
    
    private func total(of report: Report) -> String {
        let errors = report.diagnostics.filter { $0.severity == .error }.count
        let warnings = report.diagnostics.count - errors
        let fixable = report.diagnostics.filter { $0.fix != nil }.count
        let counts = [
            "\(errors) errors",
            "\(warnings) warnings",
            "\(fixable) fixable",
            "\(report.unused.count) unused",
            "\(report.unread.count) unread",
            "\(report.ignored) ignored",
            "\(report.judgements.count) rules"
        ]
        
        return counts.joined(separator: ", ")
    }
}
