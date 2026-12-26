//
//  Plumb.swift
//  plumb
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint
import LintCommandLine

@main
struct Plumb {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    static func main() {
        let folder = URL(filePath: FileManager.default.currentDirectoryPath, directoryHint: .isDirectory)
        let runner = CommandRunner(name: "plumb", style: Style(languages: [], rules: []))
        let result = runner.run(Array(CommandLine.arguments.dropFirst()), in: folder)
        
        print(result.output, terminator: "")
        FileHandle.standardError.write(Data(result.error.utf8))
        exit(result.status.rawValue)
    }
    
    // MARK: - Private
}
