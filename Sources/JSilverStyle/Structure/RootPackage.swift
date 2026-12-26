//
//  RootPackage.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct RootPackage: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "root-package",
        sentence: "A Swift package that offers no library is in a folder of the repository, not at its root.",
        reason: """
            The root holds the parts of the repository side by side: `package`, `document`, `test`. A package at the \
            root spreads its own folders among them.
            """,
        limitation: """
            One that offers a library is not found, since another package can fetch it only from the root. A tool may \
            be fetched so as well, so this is a warning.
            """,
        severity: .warning,
        examples: [
            Example(
                ["Package.swift": "let products = [Product.executable(name: \"app\", targets: [\"App\"])]"],
                findings: [Location("Package.swift")]
            ),
            Example(["Package.swift": "let products = [Product.library(name: \"App\", targets: [\"App\"])]"]),
            Example(["package/Package.swift": "let products = [Product.executable(name: \"app\", targets: [])]"])
        ]
    )
    
    static let standard: RootPackage? = RootPackage()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: File) -> [Finding] {
        guard file.path == "Package.swift", file.text?.contains(".library(") == false else { return [] }
        
        return [Finding(Location(file.path), "the package is at the root of the repository; move it into `package`")]
    }
    
    // MARK: - Private
}
