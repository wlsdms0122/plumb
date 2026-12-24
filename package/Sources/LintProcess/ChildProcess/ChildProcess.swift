//
//  ChildProcess.swift
//  LintProcess
//
//  Created by JSilver on 12/25/26.
//

import Foundation

/// A program that is handed its input and run to its end for what it writes.
///
/// It is in the process group of this process, so what ends a command from outside, such as an interrupt from the
/// terminal, ends the program too.
public struct ChildProcess {
    // MARK: - Property
    private let executable: URL
    private let arguments: [String]
    private let environment: [String: String]
    /// The one it runs in.
    private let folder: URL?
    private let input: Data
    
    // MARK: - Initializer
    /// - Parameter folder: The one it runs in, or that of this process where there is none.
    public init(
        _ executable: URL,
        arguments: [String] = [],
        environment: [String: String],
        in folder: URL? = nil,
        input: Data = Data()
    ) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.folder = folder
        self.input = input
    }
    
    // MARK: - Public
    /// Throws where the program does not start.
    public func run() throws -> ChildProcessResult {
        // A pipe holds little. A program that fills the one nobody reads yet would wait without end, and one that ends
        // before it has read all of its own would end this process too.
        let input = try temporaryFile()
        let output = try temporaryFile()
        let error = try temporaryFile()
        defer { [input, output, error].forEach { try? $0.close() } }
        
        try input.write(contentsOf: self.input)
        try input.seek(toOffset: 0)
        let ending = try ending(of: start(reading: input, writing: output, error))
        
        return ChildProcessResult(
            output: try bytes(of: output),
            error: try bytes(of: error),
            ending: ending
        )
    }
    
    // MARK: - Private
    /// An empty file that is in no folder. The system takes it away with the last process that has it open, however
    /// that one ends.
    private func temporaryFile() throws -> FileHandle {
        var name = Array("\(path(of: FileManager.default.temporaryDirectory))/plumb-XXXXXX".utf8CString)
        let descriptor = mkostemp(&name, O_CLOEXEC)
        guard descriptor != -1 else { throw systemError(errno) }
        
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        guard unlink(name) == 0 else { throw systemError(errno) }
        
        return file
    }
    
    /// All that is in `file`.
    private func bytes(of file: FileHandle) throws -> Data {
        try file.seek(toOffset: 0)
        
        return try file.readToEnd() ?? Data()
    }
    
    /// Starts the program with these files for its input, its output and its error, and says which process it is.
    private func start(reading input: FileHandle, writing output: FileHandle, _ error: FileHandle) throws -> pid_t {
        var actions: posix_spawn_file_actions_t?
        try check(posix_spawn_file_actions_init(&actions))
        defer { posix_spawn_file_actions_destroy(&actions) }
        
        for (file, descriptor) in [(input, STDIN_FILENO), (output, STDOUT_FILENO), (error, STDERR_FILENO)] {
            try check(posix_spawn_file_actions_adddup2(&actions, file.fileDescriptor, descriptor))
        }
        if let folder {
            try check(posix_spawn_file_actions_addchdir_np(&actions, path(of: folder)))
        }
        
        var attributes: posix_spawnattr_t?
        try check(posix_spawnattr_init(&attributes))
        defer { posix_spawnattr_destroy(&attributes) }
        
        // Else the program has what else is open here, and a signal that this thread blocks does not reach it.
        var blocked = sigset_t()
        sigemptyset(&blocked)
        try check(posix_spawnattr_setsigmask(&attributes, &blocked))
        try check(posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK)))
        
        let program = path(of: executable)
        let words = ([program] + arguments).map { strdup($0) }
        let variables = environment.map { strdup("\($0)=\($1)") }
        defer { (words + variables).forEach { free($0) } }
        
        var process: pid_t = 0
        try check(posix_spawn(&process, program, &actions, &attributes, words + [nil], variables + [nil]))
        
        return process
    }
    
    /// Waits for `process` to end.
    private func ending(of process: pid_t) throws -> ChildProcessEnding {
        var status: Int32 = 0
        while waitpid(process, &status, 0) == -1 {
            guard errno == EINTR else { throw systemError(errno) }
        }
        
        // The low seven bits are the signal, and the eight above the next one the status.
        let signal = status & 0x7F
        
        return signal == 0 ? .status(status >> 8 & 0xFF) : .signal(signal)
    }
    
    private func path(of file: URL) -> String {
        file.absoluteURL.path(percentEncoded: false)
    }
    
    /// Throws where `code`, what a function of the system returned, is an error.
    private func check(_ code: Int32) throws {
        guard code == 0 else { throw systemError(code) }
    }
    
    private func systemError(_ code: Int32) -> NSError {
        NSError(domain: NSPOSIXErrorDomain, code: Int(code))
    }
}
