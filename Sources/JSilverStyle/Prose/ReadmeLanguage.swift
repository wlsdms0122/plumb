//
//  ReadmeLanguage.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintMarkdown

struct ReadmeLanguage: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "readme-language",
        sentence: "The README of a repository, and that of a package in it, is in English.",
        reason: "It is the first page of the code and is read with it, by whoever finds the repository.",
        limitation: """
            It knows a language by its letters, so one written in Latin letters is not found. A translation beside it, \
            such as `README.ko.md`, is not looked at. A package is a folder with a `Package.swift`.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "README.md": "# App\n\nTurns pages.\n\n페이지를 한 장씩 넘기는 앱입니다.\n\n- 처음부터 다시 볼 수 있습니다.\n",
                    "package/README.md": "# App\n\n페이지를 한 장씩 넘기는 앱입니다.\n",
                    "package/Package.swift": "import PackageDescription\n"
                ],
                findings: [Location("README.md", line: 5), Location("package/README.md", line: 3)]
            ),
            Example([
                "README.md": "# App\n\nThe title 결제 완료 fits.\n\n```\n페이지를 한 장씩 넘기는 앱입니다.\n```\n",
                "README.ko.md": "# App\n\n페이지를 한 장씩 넘기는 앱입니다.\n",
                "document/README.md": "# Document\n\n페이지를 한 장씩 넘기는 앱입니다.\n"
            ])
        ]
    )
    
    static let standard: ReadmeLanguage? = ReadmeLanguage()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: MarkdownFile) -> [Finding] {
        let isFirstPage = file.path.parent == .root || file.neighbors.contains { $0.name == "Package.swift" }
        guard file.path.name.lowercased() == "readme.md", isFirstPage else { return [] }
        
        let foreign = file.paragraphs.filter { LanguageDetector().isForeign($0.lines.map(\.text)) }
        
        return foreign.prefix(1).map { paragraph in
            Finding(
                Location(file.path, line: paragraph.lines[0].number),
                "\(foreign.count) of \(file.paragraphs.count) paragraphs are not in English; write them in English"
            )
        }
    }
    
    // MARK: - Private
}
