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
    
    @Test("A program is in the process group of this process, so what ends a command from outside ends it too")
    func sharesGroup() throws {
        // Given
        let sut = ChildProcess(URL(filePath: "/bin/sh"), arguments: ["-c", "/bin/ps -o pgid= -p $$"], environment: [:])
        
        // When
        let result = try sut.run()
        
        // Then
        let group = String(decoding: result.output, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(group == String(getpgrp()))
    }
    
    @Test("What is handed over and written is in no folder while a program runs, so nothing is left however that ends")
    func leavesNothing() throws {
        // Given
        let names = "/usr/bin/stat -f %l"
        let sut = ChildProcess(
            URL(filePath: "/bin/sh"),
            arguments: ["-c", "cat; \(names); \(names) <&1; \(names) <&2"],
            environment: [:],
            input: Data("good\n".utf8)
        )
        
        // When
        let result = try sut.run()
        
        // Then
        #expect(String(decoding: result.output, as: UTF8.self) == "good\n0\n0\n0\n")
    }
    
    @Test("What else this process has open is not handed on")
    func keepsDescriptors() throws {
        // Given
        let descriptor = open("/dev/null", O_RDONLY)
        defer { close(descriptor) }
        let sut = ChildProcess(
            URL(filePath: "/bin/sh"),
            arguments: ["-c", "test -e /dev/fd/0 && test ! -e /dev/fd/\(descriptor)"],
            environment: [:]
        )
        
        // When
        let result = try sut.run()
        
        // Then
        #expect(result.ending == .status(0))
    }
    
    @Test("A signal that is blocked where a program is started from reaches the program")
    func unblocksSignals() throws {
        // Given
        var blocked = sigset_t()
        var former = sigset_t()
        sigemptyset(&blocked)
        sigaddset(&blocked, SIGTERM)
        pthread_sigmask(SIG_BLOCK, &blocked, &former)
        defer { pthread_sigmask(SIG_SETMASK, &former, nil) }
        let sut = ChildProcess(URL(filePath: "/bin/sh"), arguments: ["-c", "kill -TERM $$; exit 3"], environment: [:])
        
        // When
        let result = try sut.run()
        
        // Then
        #expect(result.ending == .signal(SIGTERM))
    }
    
    @Test("The path of a program is what the system makes of it, a `..` behind a link included", arguments: [
        "link/../shell", "inner//../shell", "inner/.././shell"
    ])
    func findsProgram(path: String) throws {
        // Given
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let outer = folder.appending(path: "outer")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(
            at: outer.appending(path: "inner"),
            withIntermediateDirectories: true
        )
        for (link, target) in [("link", "outer/inner"), ("inner", "outer/inner"), ("outer/shell", "/bin/sh")] {
            try FileManager.default.createSymbolicLink(
                atPath: folder.appending(path: link).path(percentEncoded: false),
                withDestinationPath: target
            )
        }
        let sut = ChildProcess(
            URL(filePath: "\(folder.path(percentEncoded: false))/\(path)"),
            arguments: ["-c", "exit 3"],
            environment: [:]
        )
        
        // When
        let result = try sut.run()
        
        // Then
        #expect(result.ending == .status(3))
    }
    
    @Test("A program that is not there is an error")
    func throwsWithoutProgram() {
        // Given
        let sut = ChildProcess(URL(filePath: "/nowhere"), arguments: [], environment: [:])
        
        // When
        let error = #expect(throws: POSIXError.self) { try sut.run() }
        
        // Then
        #expect(error?.code == .ENOENT)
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
