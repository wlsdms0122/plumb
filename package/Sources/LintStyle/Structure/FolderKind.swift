//
//  FolderKind.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct FolderKind: Rule {
    private enum Kind {
        case group
        case module
        /// The one in a module for its models.
        case model
        /// The one in that for the extensions of the models.
        case modelExtension
    }
    
    // MARK: - Property
    static let description = RuleDescription(
        name: "folder-kind",
        sentence: """
            A folder is a group, which holds folders alone, or a module, which holds no folder but `model`, and that \
            one none but `model_extension`.
            """,
        reason: """
            A path should say which concept owns the code. In a folder that is both, the modules beside its sources \
            look like parts of its concept, and nothing tells which they are.
            """,
        limitation: """
            Only sources count: a group with a resource in it, and a folder of resources in a module, are not found.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Format/Format.swift": "struct Format {}",
                    "Sources/App/Format/Model/Field.swift": "struct Field {}",
                    "Sources/App/Format/JSON/JSON.swift": "struct JSON {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Format/JSON")]
            ),
            Example(
                [
                    "Sources/App/Format/Format.swift": "struct Format {}",
                    "Sources/App/Format/Extension/Format+JSON.swift": "extension Format {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Format/Extension")]
            ),
            Example(
                [
                    "Sources/App/Format/Format.swift": "struct Format {}",
                    "Sources/App/Format/Model/Field/Field.swift": "struct Field {}",
                    "Sources/App/Format/Model/Extension/Width/Width+Literal.swift": "extension Width {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Format/Model/Field"),
                    Location("Sources/App/Format/Model/Extension/Width")
                ]
            ),
            Example(
                [
                    "Sources/App/Format/Field/Field.swift": "struct Field {}",
                    "Sources/App/Format/Field/Model/Width.swift": "struct Width {}",
                    "Sources/App/Format/Field/Model/Extension/Width+Literal.swift": "extension Width {}",
                    "Sources/App/Format/JSON/JSON.swift": "struct JSON {}",
                    "Sources/App/Format/JSON/Resource/schema.json": "{}",
                    "Sources/App/Model/Model.swift": "struct Model {}",
                    "Sources/App/Model/Model/Layer.swift": "struct Layer {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: FolderKind? = FolderKind(model: "Model", modelExtension: "Extension")
    
    /// The folder in a module for the models it is made with.
    let model: String
    /// The folder in that one for the extensions of the models.
    let modelExtension: String
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in folder: Folder) -> [Finding] {
        guard folder.root != nil else { return [] }
        
        let name = folder.path.name
        switch kind(of: folder) {
        case .group:
            return []
            
        case .module:
            return findings(in: folder, but: model) { inner in
                "`\(name)` holds sources, so it is a module and `\(inner)` cannot be in it; put them side by side"
            }
            
        case .model:
            return findings(in: folder, but: modelExtension) { inner in
                """
                `\(name)` is for the models of the module around it, so `\(inner)` cannot be in it; put its files \
                right in `\(name)`, or make it a module of its own
                """
            }
            
        case .modelExtension:
            return findings(in: folder, but: nil) { inner in
                """
                `\(name)` is for the extensions of models, so `\(inner)` cannot be in it; put its files right in \
                `\(name)`
                """
            }
        }
    }
    
    // MARK: - Private
    /// What a folder is turns on what the one around it is, as far up as the source root.
    private func kind(of folder: Folder) -> Kind {
        if let parent = folder.parent, parent.root == folder.root {
            switch kind(of: parent) {
            case .module where folder.path.name == model: return .model
            case .model where folder.path.name == modelExtension: return .modelExtension
            default: break
            }
        }
        
        return folder.sources.isEmpty ? .group : .module
    }
    
    /// One for each folder of sources in `folder` whose name is not `part`.
    private func findings(in folder: Folder, but part: String?, message: (String) -> String) -> [Finding] {
        folder.sourceFolders.filter { $0.name != part }.map { Finding(Location($0), message($0.name)) }
    }
}
