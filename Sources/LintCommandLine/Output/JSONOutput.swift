//
//  JSONOutput.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// A report as one JSON object on one line, for a program.
struct JSONOutput: Output {
    private struct ReportObject: Encodable {
        let diagnostics: [DiagnosticObject]
        let unused: [UnusedObject]
        let unread: [UnreadObject]
        let unrooted: [String]
        let ignored: Int
        let rules: [RuleObject]
    }
    
    private struct DiagnosticObject: Encodable {
        let rule: String
        let severity: String
        let place: String
        let line: Int?
        let message: String
        let fixable: Bool
    }
    
    private struct UnusedObject: Encodable {
        let configuration: String
        let rule: String?
        let pattern: String
        let regex: String?
    }
    
    private struct UnreadObject: Encodable {
        let place: String
        let reason: String
    }
    
    private struct RuleObject: Encodable {
        let rule: String
        let read: Int
        let judged: Int
        let hidden: Int
    }
    
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    func text(of report: Report) throws -> String {
        let object = ReportObject(
            diagnostics: report.diagnostics.map { diagnostic in
                DiagnosticObject(
                    rule: diagnostic.rule.text,
                    severity: diagnostic.severity.rawValue,
                    place: diagnostic.location.place.text,
                    line: diagnostic.location.line,
                    message: diagnostic.message,
                    fixable: diagnostic.fix != nil
                )
            },
            unused: report.unused.map { entry in
                UnusedObject(
                    configuration: entry.configuration.text,
                    rule: entry.rule?.text,
                    pattern: entry.pattern,
                    regex: entry.expression
                )
            },
            unread: report.unread.map { UnreadObject(place: $0.place.text, reason: $0.reason) },
            unrooted: report.unrooted.map(\.text),
            ignored: report.ignored,
            rules: report.judgements.map { judgement in
                RuleObject(
                    rule: judgement.rule.text,
                    read: judgement.read,
                    judged: judgement.judged,
                    hidden: judgement.hidden
                )
            }
        )
        
        // One report has one text, and without an order the keys have a new one in each run.
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        
        return String(decoding: try encoder.encode(object), as: UTF8.self) + "\n"
    }
    
    // MARK: - Private
}
