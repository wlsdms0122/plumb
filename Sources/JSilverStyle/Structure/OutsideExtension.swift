//
//  OutsideExtension.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct OutsideExtension: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "outside-extension",
        sentence: """
            The extension of a type from outside a module is in the `model_extension_folder` of its `model_folder`, \
            not beside the sources of the module.
            """,
        reason: """
            What is at the root of a module is what the module is. A type of another module or of a library is not, \
            and extending it only serves the models here.
            """,
        limitation: """
            It goes by the names of files, `Type.swift` and `Type+Feature.swift`, so a type declared in a file of \
            another name is taken for one from outside. An extension can be what a module is: one whose feature has \
            the name of the module is not found, nor is any in a module of extensions alone. A source root under \
            `tests_folder` is not looked at.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/String+Line.swift": "extension String {}",
                    "Sources/App/Leaf/Leaf.swift": "struct Leaf {}",
                    "Sources/App/Leaf/Page+Text.swift": "extension Page {}",
                    "Sources/App/Leaf/Model/Width.swift": "struct Width {}",
                    "Sources/App/Leaf/Model/Int+Width.swift": "extension Int {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/String+Line.swift"),
                    Location("Sources/App/Leaf/Page+Text.swift"),
                    Location("Sources/App/Leaf/Model/Int+Width.swift")
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Page+Text.swift": "extension Page {}",
                    "Sources/App/Page/Model/Width.swift": "struct Width {}",
                    "Sources/App/Page/Model/Extension/String+Page.swift": "extension String {}",
                    "Sources/App/Style/Style+App.swift": "extension Style {}",
                    "Sources/App/Math/Library+Math.swift": "extension Library {}",
                    "Sources/App/Math/Sum.swift": "struct Sum {}",
                    "Tests/AppTests/Support/Fixture.swift": "struct Fixture {}",
                    "Tests/AppTests/Support/Date+Fixture.swift": "extension Date {}"
                ],
                configuration: "source_roots = [\"Sources/*\", \"Tests/*\"]"
            )
        ]
    )
    
    static let standard: OutsideExtension? = OutsideExtension(
        modelFolder: "Model",
        modelExtensionFolder: "Extension",
        testsFolder: "Tests"
    )
    
    /// The folder in a module for the models it is made with.
    let modelFolder: String
    /// The folder in that one for the extensions of the models.
    let modelExtensionFolder: String
    /// The folder that the source roots of tests are in.
    let testsFolder: String
    
    // MARK: - Initializer
    // MARK: - Public
    /// The root of a module that has a folder of models is looked at from that folder, which sees both.
    func findings(in folder: Folder) -> [Finding] {
        guard let root = folder.root, !root.names.contains(Substring(testsFolder)) else { return [] }
        
        if folder.path.name == modelFolder, let module = folder.parent, module.root == root, !module.sources.isEmpty {
            return findings(in: module.sources + folder.sources, of: module)
        }
        guard
            folder.path.name != modelExtensionFolder,
            !folder.sourceFolders.contains(where: { $0.name == modelFolder })
        else { return [] }
        
        return findings(in: folder.sources, of: folder)
    }
    
    // MARK: - Private
    private func findings(in sources: [Path], of module: Folder) -> [Finding] {
        let own = Set(sources.map(SourceName.init).filter { !$0.isExtension }.map(\.outerType))
        guard !own.isEmpty else { return [] }
        
        return sources.compactMap { source in
            let name = SourceName(source)
            guard let feature = name.feature, feature != module.path.name, !own.contains(name.outerType) else {
                return nil
            }
            
            return Finding(
                Location(source),
                """
                `\(name.outerType)` is not of `\(module.path.name)`; put its extension in \
                `\(module.path)/\(modelFolder)/\(modelExtensionFolder)`, or in the module it is about
                """
            )
        }
    }
}
