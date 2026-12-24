//
//  TestExternalFactor.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct TestExternalFactor: Rule {
    private enum Factor: String {
        case clock = "the clock"
        case network = "the network"
        case hardware = "the hardware"
        case chance = "chance"
    }
    
    /// A factor as one declaration has it.
    private struct Origin: Hashable {
        let declaration: SyntaxIdentifier?
        let factor: Factor
    }
    
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-external-factor",
        sentence: "A test does not turn on the clock, the network, the hardware or chance.",
        reason: """
            The same code has the same result wherever and whenever it is tested. A test that turns on something else \
            fails where nothing is wrong, and is then no longer believed.
            """,
        limitation: """
            It knows some names of the system's libraries. A sleep that something else ends does no harm, so this is a \
            warning. `Date()` as an argument is mostly a date that has to be there and is passed by, though what it is \
            given to may turn on it. What the tested code itself asks of the system is not seen.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("A page loads")
                            func loads() async throws {
                                let start = Date()
                                let sut = Page(width: Int.random(in: 1...9))
                                let (data, _) = try await URLSession.shared.data(from: sut.url)
                                try await Task.sleep(for: .seconds(1))
                                #expect(Date().timeIntervalSince(start) < 2)
                            }

                            @Test("A page is drawn", .enabled(if: MTLCreateSystemDefaultDevice() != nil))
                            func draws() {}
                        }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Page/PageTests.swift", line: 4),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 5),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 6),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 11)
                ]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        @Test("A page keeps its date")
                        func keepsDate() async throws {
                            var generator = SeededGenerator(seed: 1)
                            let sut = Page(created: Date(timeIntervalSince1970: 0), read: Date(), clock: TestClock())
                            sut.width = Int.random(in: 1...9, using: &generator)
                            try await sut.clock.sleep(for: .seconds(1))
                            #expect(sut.created == sut.now)
                        }

                        @Test("A page that is closed stops its work")
                        func stops() async {
                            let sut = Page()
                            await sut.run {
                                while !Task.isCancelled { try? await Task.sleep(for: .milliseconds(1)) }
                            }
                        }
                    }
                    """,
                "Sources/App/Page/Page.swift": "let created = Date()"
            ])
        ]
    )
    
    static let standard: TestExternalFactor? = TestExternalFactor()
    
    /// Functions, and types whose making is enough.
    private static let calls: [String: Factor] = [
        "sleep": .clock, "usleep": .clock, "nanosleep": .clock, "CFAbsoluteTimeGetCurrent": .clock,
        "mach_absolute_time": .clock, "clock_gettime": .clock, "CACurrentMediaTime": .clock,
        "NWConnection": .network, "NWPathMonitor": .network,
        "MTLCreateSystemDefaultDevice": .hardware, "VTCompressionSessionCreate": .hardware, "AVAssetWriter": .hardware
    ]
    
    /// Members of a type, by both names.
    private static let members: [String: Factor] = [
        "Date.now": .clock, "ContinuousClock.now": .clock, "SuspendingClock.now": .clock, "DispatchTime.now": .clock,
        "DispatchWallTime.now": .clock, "Task.sleep": .clock, "Thread.sleep": .clock,
        "URLSession.shared": .network,
        "ProcessInfo.processInfo.activeProcessorCount": .hardware, "ProcessInfo.processInfo.physicalMemory": .hardware
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    /// One for each factor of each declaration, at the first use: a test that waits twice has one thing to change.
    func findings(in tests: SwiftTestFile) -> [Finding] {
        var known: Set<Origin> = []
        
        return tests.file.tree.tokens(viewMode: .sourceAccurate).compactMap { token in
            guard
                let (name, factor) = use(at: token),
                known.insert(Origin(declaration: declaration(around: token), factor: factor)).inserted
            else { return nil }
            
            return Finding(
                tests.file.location(of: token),
                "`\(name)` makes it turn on \(factor.rawValue); give the test what it needs of that as a value"
            )
        }
    }
    
    // MARK: - Private
    /// The member that `token` is in, or what is at the top of the file around it.
    private func declaration(around token: TokenSyntax) -> SyntaxIdentifier? {
        var node = token.parent
        var last: SyntaxIdentifier?
        while let current = node, !current.is(MemberBlockItemSyntax.self) {
            last = current.is(CodeBlockItemSyntax.self) ? current.id : last
            node = current.parent
        }
        
        return node?.id ?? last
    }
    
    /// What `token` names of the system, where it is the last name of it.
    private func use(at token: TokenSyntax) -> (name: String, factor: Factor)? {
        guard case .identifier = token.tokenKind, let reference = token.parent?.as(DeclReferenceExprSyntax.self) else {
            return nil
        }
        
        if let member = reference.parent?.as(MemberAccessExprSyntax.self), member.declName.id == reference.id {
            return use(of: member, named: token.text)
        }
        guard
            let call = reference.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == reference.id
        else { return nil }
        
        if token.text == "Date" {
            // With an argument it is a date of the test's own.
            return call.arguments.isEmpty && call.parent?.is(LabeledExprSyntax.self) != true ? ("Date()", .clock) : nil
        }
        
        return Self.calls[token.text].map { (token.text, $0) }
    }
    
    private func use(of member: MemberAccessExprSyntax, named name: String) -> (name: String, factor: Factor)? {
        switch name {
        case "asyncAfter":
            return (name, .clock)
            
        case "random", "randomElement", "shuffled", "shuffle":
            return isUnseeded(member) ? (name, .chance) : nil
            
        case "sleep" where isUntilCancelled(member):
            return nil
            
        default:
            let path = member.trimmedDescription
            
            return Self.members[path].map { (path, $0) }
        }
    }
    
    /// Whether `member` is called, and with no generator to take from.
    private func isUnseeded(_ member: MemberAccessExprSyntax) -> Bool {
        guard
            let call = member.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == member.id
        else { return false }
        
        return !call.arguments.contains { $0.label?.text == "using" }
    }
    
    /// Whether `member` is in a loop that a cancellation ends, however long each turn of it is.
    private func isUntilCancelled(_ member: MemberAccessExprSyntax) -> Bool {
        var node = member.parent
        while let current = node, !current.is(MemberBlockItemSyntax.self) {
            if let loop = current.as(WhileStmtSyntax.self) {
                return loop.conditions.trimmedDescription == "!Task.isCancelled"
            }
            node = current.parent
        }
        
        return false
    }
}
