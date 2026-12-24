//
//  GitTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
@testable import Lint
import LintTestSupport
import Testing

@Suite("Git")
struct GitTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The variables that git gives a hook do not lead it elsewhere")
    func leavesOutHookVariables() throws {
        // Given
        let repository = try TemporaryRepository()
        let environment = ProcessInfo.processInfo.environment.merging(["GIT_DIR": "/nowhere"]) { $1 }
        let sut = Git(folder: repository.folder, environment: environment)
        
        // When
        let isInside = try sut.line(["rev-parse", "--is-inside-work-tree"])
        
        // Then
        #expect(isInside == "true")
    }
    
    @Test("What git warns of is read however long it is")
    func readsLongWarning() throws {
        // Given
        let repository = try TemporaryRepository()
        // Where nobody reads what it writes it gives up, so that the test fails and does not wait without end.
        let alarm = "sigaction(SIGALRM, POSIX::SigAction->new(sub { _exit(1) })); alarm 5"
        let script = "!perl -MPOSIX -e '\(alarm); print STDERR q(a) x 200000; print q(b) x 200000'"
        let sut = Git(folder: repository.folder)
        
        // When
        let (output, warnings) = try sut.run(["-c", "alias.warn=\(script)", "warn"])
        
        // Then
        #expect(output.count == 200_000)
        #expect(warnings.count == 200_000)
    }
    
    // MARK: - Public
    // MARK: - Private
}
