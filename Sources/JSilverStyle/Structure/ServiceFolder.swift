//
//  ServiceFolder.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct ServiceFolder: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "service-folder",
        sentence: "The name of a folder does not end with `Service`.",
        reason: """
            A folder is an area and a type is an object in it: `Lint` holds `LintService`. Named after the one type, \
            the folder says nothing of the rest it holds.
            """,
        limitation: "`Service` alone is the name of a tier and is not found. Neither is a source root.",
        severity: .warning,
        examples: [
            Example(
                ["Sources/App/Service/PageService/PageService.swift": "struct PageService {}"],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Service/PageService")]
            ),
            Example(
                [
                    "Sources/App/Service/Page/PageService.swift": "struct PageService {}",
                    "Sources/PushService/Push/Push.swift": "struct Push {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: ServiceFolder? = ServiceFolder()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in folder: Folder) -> [Finding] {
        let suffix = "Service"
        let name = folder.path.name
        guard folder.root != nil, folder.path != folder.root, name.hasSuffix(suffix), name != suffix else { return [] }
        
        return [
            Finding(
                Location(folder.path),
                "a folder is an area and not the object in it; name it `\(name.dropLast(suffix.count))`"
            )
        ]
    }
    
    // MARK: - Private
}
