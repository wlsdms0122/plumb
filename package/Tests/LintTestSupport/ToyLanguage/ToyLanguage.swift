//
//  ToyLanguage.swift
//  LintTestSupport
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A language of three kinds of line: `# comment`, `type Name` and `use Name`.
public struct ToyLanguage: Language {
    // MARK: - Property
    public let extensions: Set<String> = ["toy"]
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - Public
    public func sourceFiles(in repository: Repository) throws(ReadFailure) -> ReadResult<SourceFile> {
        let result = try repository.sources(withExtensions: extensions)
        var homes: [String: Path] = [:]
        for file in result.subjects {
            for (_, name) in names(after: "type", in: file) {
                homes[name] = file.path
            }
        }
        
        return ReadResult(
            subjects: result.subjects.map { file in
                sourceFile(file, root: repository.sourceRoot(of: file.path), homes: homes)
            },
            failures: result.failures
        )
    }
    
    // MARK: - Private
    private func sourceFile(_ file: File, root: Path?, homes: [String: Path]) -> SourceFile {
        SourceFile(
            path: file.path,
            root: root,
            text: file.text ?? "",
            comments: comments(in: file),
            declarations: names(after: "type", in: file).map { line, name in
                Declaration(name: name, kind: "type", line: line)
            },
            dependencies: names(after: "use", in: file).compactMap { line, name in
                homes[name].map { Dependency(target: $0, name: name, line: line) }
            }
        )
    }
    
    private func names(after word: String, in file: File) -> [(line: Int, name: String)] {
        lines(of: file)
            .filter { $0.text.hasPrefix("\(word) ") }
            .map { ($0.line, String($0.text.dropFirst(word.count + 1))) }
    }
    
    private func comments(in file: File) -> [Comment] {
        var comments: [(line: Int, lines: [String])] = []
        for (line, text) in lines(of: file) where text.hasPrefix("#") {
            if let last = comments.last, last.line + last.lines.count == line {
                comments[comments.count - 1].lines.append(text)
            } else {
                comments.append((line, [text]))
            }
        }
        
        return comments.map { line, lines in
            Comment(
                form: .line,
                isDocumentation: false,
                line: line,
                lines: lines,
                texts: lines.map { String($0.dropFirst().drop { $0 == " " }) }
            )
        }
    }
    
    private func lines(of file: File) -> [(line: Int, text: String)] {
        file.lines.enumerated().map { ($0.offset + 1, String($0.element)) }
    }
}
