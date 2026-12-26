//
//  ErrorInModel.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct ErrorInModel: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "error-in-model",
        sentence: "An error is at the root of its module, not in its `model_folder`.",
        reason: """
            What a module throws is part of what it promises, as its functions are. A reader finds it beside the type \
            that throws it and not among the values that type works with.
            """,
        limitation: """
            An error is a type whose name ends with `Error`, or that inherits from something whose name does, by its \
            declaration, an extension or a protocol of the repository. One inside another type goes where that type \
            does.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Model/PageError.swift": "enum PageError: Error {}",
                    "Sources/App/Page/Model/Conflict.swift": "\nstruct Conflict: AppError, Sendable {}",
                    "Sources/App/Page/Model/Refusal.swift": "struct Refusal {}\n\nextension Refusal: Failure {}",
                    "Sources/App/Page/Failure.swift": "protocol Failure: Error {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/Model/PageError.swift", line: 1),
                    Location("Sources/App/Page/Model/Conflict.swift", line: 2),
                    Location("Sources/App/Page/Model/Refusal.swift", line: 1)
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/PageError.swift": "enum PageError: Error {}",
                    "Sources/App/Page/Model/ErrorReport.swift": "struct ErrorReport: Codable {}",
                    "Sources/App/Page/Model/Width.swift": "struct Width {\n    enum Failure: Error {}\n}",
                    "Sources/App/Model/Model.swift": "struct Model {}",
                    "Sources/App/Model/ModelError.swift": "enum ModelError: Error {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: ErrorInModel? = ErrorInModel(modelFolder: "Model")
    
    /// The folder in a module for the models it is made with.
    let modelFolder: String
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in swiftFolder: SwiftFolder) -> [Finding] {
        let folder = swiftFolder.folder
        guard
            folder.root != nil,
            folder.path.name == modelFolder,
            let module = folder.parent, module.root == folder.root, !module.sources.isEmpty
        else { return [] }
        
        return swiftFolder.types
            .filter { $0.isTopLevel && $0.isError }
            .map { type in
                Finding(
                    type.location,
                    "`\(type.name)` is an error; put it beside the type that throws it, in `\(module.path)`"
                )
            }
    }
    
    // MARK: - Private
}
