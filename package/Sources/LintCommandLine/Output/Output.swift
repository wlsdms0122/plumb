//
//  Output.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A form a report is written in.
protocol Output: Sendable {
    func text(of report: Report) throws -> String
}
