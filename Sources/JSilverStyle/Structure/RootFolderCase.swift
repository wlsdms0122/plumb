//
//  RootFolderCase.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct RootFolderCase: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "root-folder-case",
        sentence: "The folders at the root of the repository are named in small letters.",
        reason: """
            They are the parts of a repository, such as `package`, `document` and `test`, and not modules or types, \
            whose names begin with a capital.
            """,
        limitation: """
            A tool may ask for the name, so this is a warning. Those that a Swift package has beside its manifest are \
            not found, nor is a folder with an extension, which is a document of some tool.
            """,
        severity: .warning,
        examples: [
            Example(
                ["Document/guide.md": "# Guide", "package/Sources/App/Page/Page.swift": "struct Page {}"],
                findings: [Location("Document")]
            ),
            Example([
                "Package.swift": "let name = \"App\"",
                "Sources/App/Page/Page.swift": "struct Page {}",
                "App.xcodeproj/project.pbxproj": "{}",
                "document/Guide/guide.md": "# Guide",
                ".github/CODEOWNERS": "*"
            ])
        ]
    )
    
    static let standard: RootFolderCase? = RootFolderCase()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in folder: Folder) -> [Finding] {
        let name = folder.path.name
        guard
            folder.parent?.path == .root,
            name.contains(where: \.isUppercase),
            !name.dropFirst().contains("."),
            !["Sources", "Tests", "Plugins", "Snippets"].contains(name)
        else { return [] }
        
        return [Finding(Location(folder.path), "it is at the root of the repository; name it `\(name.lowercased())`")]
    }
    
    // MARK: - Private
}
