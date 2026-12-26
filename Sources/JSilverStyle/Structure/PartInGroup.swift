//
//  PartInGroup.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct PartInGroup: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "part-in-group",
        sentence: """
            A group holds no `model_folder` and no `model_extension_folder`, which are the parts of a module.
            """,
        reason: """
            A folder in a group is named after its concept. `Model` and `Extension` say what kind of thing is inside \
            and not what it is about, which only the module around them could tell.
            """,
        limitation: """
            A folder with a source that has the folder's name in its own is taken for a module of that concept, so \
            `Model` with `PageModel` in it is not found. In a source root under `tests_folder` a `model_folder` is \
            not looked at, since it stands where the one it tests does.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Extension/String+Line.swift": "extension String {}",
                    "Sources/App/Page/Leaf/Leaf.swift": "struct Leaf {}",
                    "Sources/App/Page/Model/Width.swift": "struct Width {}",
                    "Sources/App/Page/Model/Extension/Width+Literal.swift": "extension Width {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Extension"), Location("Sources/App/Page/Model")]
            ),
            Example(
                [
                    "Sources/App/Model/LanguageModel.swift": "struct LanguageModel {}",
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Model/Width.swift": "struct Width {}",
                    "Sources/App/Page/Model/Extension/Width+Literal.swift": "extension Width {}",
                    "Tests/AppTests/Page/Model/WidthTests.swift": "struct WidthTests {}"
                ],
                configuration: "source_roots = [\"Sources/*\", \"Tests/*\"]"
            )
        ]
    )
    
    static let standard: PartInGroup? = PartInGroup(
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
    func findings(in folder: Folder) -> [Finding] {
        guard let root = folder.root, let parent = folder.parent, parent.root == root, parent.sources.isEmpty else {
            return []
        }
        
        let name = folder.path.name
        let isPart = name == modelFolder && !root.names.contains(Substring(testsFolder))
            || name == modelExtensionFolder && parent.path.name != modelFolder
        guard isPart, !folder.sources.contains(where: { SourceName($0).outerType.contains(name) }) else { return [] }
        
        return [
            Finding(
                Location(folder.path),
                """
                `\(parent.path.name)` holds no source, so `\(name)` is a part of no module; name it after the concept \
                in it, or move its files to the modules they are of
                """
            )
        ]
    }
    
    // MARK: - Private
}
