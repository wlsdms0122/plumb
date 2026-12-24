//
//  TemporaryRepository.swift
//  LintTestSupport
//
//  Created by JSilver on 12/24/26.
//

import Foundation

/// A git repository in a temporary folder, which goes with it.
public final class TemporaryRepository {
    // MARK: - Property
    public let folder: URL
    
    // MARK: - Initializer
    public init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "plumb-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try git("init", "--quiet")
    }
    
    // MARK: - Public
    public func write(_ text: String, to path: String) throws {
        try write(Data(text.utf8), to: path)
    }
    
    public func write(_ bytes: Data, to path: String) throws {
        let location = folder.appending(path: path)
        try FileManager.default.createDirectory(
            at: location.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try bytes.write(to: location)
    }
    
    /// Puts a symbolic link at `path`, which leads to `target`.
    public func link(_ path: String, to target: String) throws {
        try FileManager.default.createSymbolicLink(
            atPath: folder.appending(path: path).path(percentEncoded: false),
            withDestinationPath: target
        )
    }
    
    public func read(_ path: String) throws -> String {
        try String(contentsOf: folder.appending(path: path), encoding: .utf8)
    }
    
    public func git(_ arguments: String...) throws {
        try run(arguments, input: Data())
    }
    
    /// Has git track an empty file under `name`, whatever bytes that is, with nothing on the disk.
    public func track(_ name: Data) throws {
        let entry = Data("100644 e69de29bb2d1d6434b8b29ae775ad8c2e48c5391\t".utf8) + name + Data([0])
        try run(["update-index", "-z", "--index-info"], input: entry)
    }
    
    /// Sets what may be done with the file or the folder at `path`.
    public func allow(_ permissions: Int, at path: String) throws {
        try FileManager.default.setAttributes(
            [.posixPermissions: permissions],
            ofItemAtPath: folder.appending(path: path).path(percentEncoded: false)
        )
    }
    
    // MARK: - Private
    private func run(_ arguments: [String], input: Data) throws {
        let identity = ["-c", "user.name=test", "-c", "user.email=test@example.com", "-c", "commit.gpgsign=false"]
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(filePath: "/usr/bin/env")
        process.arguments = ["git", "-C", folder.path(percentEncoded: false)] + identity + arguments
        process.standardInput = pipe
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        try pipe.fileHandleForWriting.write(contentsOf: input)
        try pipe.fileHandleForWriting.close()
        process.waitUntilExit()
        
        guard process.terminationStatus == 0 else { throw CocoaError(.executableRuntimeMismatch) }
    }
    
    deinit {
        try? FileManager.default.removeItem(at: folder)
    }
}
