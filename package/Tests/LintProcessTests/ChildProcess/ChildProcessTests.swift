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
        #expect(result.ending == .status(3))
    }
    
    @Test("A program is handed its input in the folder it is to run in, and a signal that ends it is told")
    func handsInput() throws {
        // Given
        let folder = FileManager.default.temporaryDirectory
        let sut = ChildProcess(
            URL(filePath: "/bin/sh"),
            arguments: ["-c", "cat; /bin/pwd -P >&2; kill -9 $$"],
            environment: [:],
            in: folder,
            input: Data("good\0\n".utf8)
        )
        
        // When
        let result = try sut.run()
        
        // Then
        #expect(result.output == Data("good\0\n".utf8))
        #expect(String(decoding: result.error, as: UTF8.self) == "\(try #require(resolved(folder)))\n")
        #expect(result.ending == .signal(9))
    }
    
    @Test("A program that answers while it reads, or does not read at all, is run to its end", .timeLimit(.minutes(1)))
    func handsLongInput() throws {
        // Given
        let input = Data(repeating: UInt8(ascii: "a"), count: 32 << 20)
        let sut = { (command: String) in
            ChildProcess(URL(filePath: "/bin/sh"), arguments: ["-c", command], environment: [:], input: input)
        }
        
        // When
        let echoed = try sut("/usr/bin/tee /dev/stderr").run()
        let unread = try sut("exit 4").run()
        
        // Then
        #expect(echoed.output == input)
        #expect(echoed.error == input)
        #expect(unread.ending == .status(4))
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
    /// The path of `folder` with no symbolic link on the way.
    private func resolved(_ folder: URL) -> String? {
        guard let path = realpath(folder.path(percentEncoded: false), nil) else { return nil }
        
        defer { free(path) }
        
        return String(cString: path)
    }
}
