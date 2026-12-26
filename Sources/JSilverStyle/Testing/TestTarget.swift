//
//  TestTarget.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct TestTarget: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-target",
        sentence: "Each target in `Sources` has a test target of its own in `Tests`, `<Target>Tests`.",
        reason: """
            Tested through a target above it, a target is tested together with that one: what breaks does not say \
            which of the two is wrong, and what nothing tests is not seen.
            """,
        limitation: """
            Targets are known by their folders, not by the manifest, so one under another name or in another place is \
            taken for missing, and this is a warning. A target that is nothing but the file a program starts in is \
            passed by.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Package.swift": "import PackageDescription",
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/AppText/Text/Text.swift": "struct Text {}",
                    "Tests/AppTests/Page/PageTests.swift": "struct PageTests {}"
                ],
                findings: [Location("Sources/AppText")]
            ),
            Example([
                "package/Package.swift": "import PackageDescription",
                "package/Sources/App/Page/Page.swift": "struct Page {}",
                "package/Sources/CApp/page.c": "",
                "package/Sources/app-tool/main.swift": "App.run()",
                "package/Tests/AppTests/Page/PageTests.swift": "struct PageTests {}",
                "package/Tests/AppTestSupport/Folder/TemporaryFolder.swift": "struct TemporaryFolder {}"
            ])
        ]
    )
    
    static let standard: TestTarget? = TestTarget()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in package: SwiftPackage) -> [Finding] {
        let tested = Set(package.tests.map(\.name))
        
        return package.sources
            .filter { !tested.contains("\($0.name)Tests") && !($0.entry != nil && $0.files.count == 1) }
            .map { target in
                Finding(
                    Location(target.folder),
                    "nothing tests `\(target.name)` alone; give it a target `\(target.name)Tests`"
                )
            }
    }
    
    // MARK: - Private
}
