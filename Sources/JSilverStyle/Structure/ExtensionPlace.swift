//
//  ExtensionPlace.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct ExtensionPlace: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "extension-place",
        sentence: """
            In a module, the extension of a type at its root is at the root, and that of a type in `model_folder` is \
            in the `model_extension_folder` there.
            """,
        reason: """
            An extension is of its type, so it is found where the type is: what the module is at its root, and what \
            it is made with in the folder for that.
            """,
        limitation: """
            It goes by the names of files, `Type.swift` and `Type+Feature.swift`, and looks only where the module has \
            a `model_folder`. The extension of a type of another module is not found.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Width+Literal.swift": "extension Width {}",
                    "Sources/App/Page/Model/Width.swift": "struct Width {}",
                    "Sources/App/Page/Model/Width+Text.swift": "extension Width {}",
                    "Sources/App/Page/Model/Page+Text.swift": "extension Page {}",
                    "Sources/App/Page/Model/Extension/Page+Literal.swift": "extension Page {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/Width+Literal.swift"),
                    Location("Sources/App/Page/Model/Width+Text.swift"),
                    Location("Sources/App/Page/Model/Page+Text.swift"),
                    Location("Sources/App/Page/Model/Extension/Page+Literal.swift")
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Page+Text.swift": "extension Page {}",
                    "Sources/App/Page/Model/Width.swift": "struct Width { struct Unit {} }",
                    "Sources/App/Page/Model/Extension/Width.Unit+Text.swift": "extension Width.Unit {}",
                    "Sources/App/Page/Model/Extension/String+Page.swift": "extension String {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: ExtensionPlace? = ExtensionPlace(modelFolder: "Model", modelExtensionFolder: "Extension")
    
    /// The folder in a module for the models it is made with.
    let modelFolder: String
    /// The folder in that one for the extensions of the models.
    let modelExtensionFolder: String
    
    // MARK: - Initializer
    // MARK: - Public
    /// The folder of the models sees the root of the module above it, and the one of their extensions sees both.
    func findings(in folder: Folder) -> [Finding] {
        guard folder.root != nil, let parent = folder.parent, parent.root == folder.root else { return [] }
        
        if folder.path.name == modelFolder, !parent.sources.isEmpty {
            let cores = types(in: parent)
            let models = types(in: folder)
            
            return extensions(in: parent, of: models.subtracting(cores)).map { finding($0, ofModelIn: folder) }
                + extensions(in: folder, of: models.subtracting(cores)).map { finding($0, ofModelIn: folder) }
                + extensions(in: folder, of: cores.subtracting(models)).map { finding($0, ofCoreIn: parent) }
        }
        
        if folder.path.name == modelExtensionFolder, parent.path.name == modelFolder, let module = parent.parent {
            return extensions(in: folder, of: types(in: module).subtracting(types(in: parent)))
                .map { finding($0, ofCoreIn: module) }
        }
        
        return []
    }
    
    // MARK: - Private
    /// The types that the sources right in `folder` are named after.
    private func types(in folder: Folder) -> Set<String> {
        Set(folder.sources.map(SourceName.init).filter { !$0.isExtension }.map(\.outerType))
    }
    
    /// The sources right in `folder` that are named as extensions of one of `types`.
    private func extensions(in folder: Folder, of types: Set<String>) -> [Path] {
        folder.sources.filter { source in
            let name = SourceName(source)
            
            return name.isExtension && types.contains(name.outerType)
        }
    }
    
    private func finding(_ source: Path, ofModelIn folder: Folder) -> Finding {
        Finding(
            Location(source),
            """
            `\(SourceName(source).outerType)` is in `\(modelFolder)`; put its extension in \
            `\(folder.path)/\(modelExtensionFolder)`
            """
        )
    }
    
    private func finding(_ source: Path, ofCoreIn module: Folder) -> Finding {
        Finding(
            Location(source),
            """
            `\(SourceName(source).outerType)` is at the root of its module; put its extension beside it, in \
            `\(module.path)`
            """
        )
    }
}
