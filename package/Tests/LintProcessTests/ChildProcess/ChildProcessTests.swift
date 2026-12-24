//
//  ChildProcessTests.swift
//  LintProcessTests
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import LintProcess
import Testing

@Suite("ChildProcess")
struct ChildProcessTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("What a program writes to each of the two is told apart, with how it ended and in the environment given")
    func runs() throws {
        // Given
        let sut = ChildProcess(
            URL(filePath: "/bin/sh"),
            arguments: ["-c", "printf \"$WORD\"; printf bad >&2; exit 3"],
            environment: ["WORD": "good"]
        )
        
        // When
        let result = try sut.run()
        
        // Then
        #expect(result.output == Data("good".utf8))
        #expect(result.error == Data("bad".utf8))
        #expect(result.status == 3)
    }
    
    @Test("A program that is not there is an error")
    func throwsWithoutProgram() {
        // Given
        let sut = ChildProcess(URL(filePath: "/nowhere"), arguments: [], environment: [:])
        
        // When
        let error = #expect(throws: CocoaError.self) { try sut.run() }
        
        // Then
        #expect(error?.code == .fileNoSuchFile)
    }
    
    // MARK: - Public
    // MARK: - Private
}
