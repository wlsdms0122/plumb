//
//  GitTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

@testable import Lint
import Foundation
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
    
    // MARK: - Public
    // MARK: - Private
}
