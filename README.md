# plumb

Reads a repository without running it and points at each place that departs from a style.

It comes with no style. The rules are those of the programs it is handed, its [plugins](#write-a-plugin), and those a repository writes in its [configuration](#configure). One style is built beside it, [that of its owner](#the-style-of-jsilver):

```
$ plumb check --plugin ~/bin/plumb-jsilver
package/Sources/App/Page/Leaf: error: `Page` holds sources, so it is a module and `Leaf` cannot be in it; put them side by side [folder-kind]
package/Sources/App/Page/Page.swift:14: error: no item follows this comma; take it out [trailing-comma]
package/Package.swift: unrooted
specification-citation: judged 0 of 41, 0 hidden
tier-direction: judged 0 of 6, 0 hidden
2 errors, 0 warnings, 1 fixable, 0 unused, 0 unread, 0 ignored, 107 rules
```

What is wrong comes first, and the last line counts how much of it `plumb fix` mends. Then comes what the silence about the rest is worth: what could not be read, which source stands in no source root, which rule did not judge everything of its kind, and how many rules there were. A rule with no line judged all of it.

## Run

```
swift build -c release

plumb check [path ...] [--json]             tells what is found
plumb fix [path ...] [--allow-untracked]    mends what can be mended and tells the rest
plumb rule [name [path]]                    lists the rules, or shows one, and with a path the setting in force there
```

Each takes `--plugin <program>`, any number of times: the path of a program with rules, which are judged together. With none, and no rule in a configuration, nothing is judged, and the report ends with `0 rules`.

The repository is the one around the folder it is run in. A path narrows what is told, never what is read: a circle of modules is seen from the whole repository or not at all.

`fix` writes over files. Where git has no text of one it would write, because the file was never added, it is refused and writes nothing: `git add` the file, or give `--allow-untracked`. Of a file changed since it was added git has only the older text, so add it again first to keep what is there now.

| Exit status | |
|---|---|
| 0 | no error, and nothing unused |
| 1 | an error, or something in a configuration that nothing answers to |
| 2 | something could not be read or written, or the command was refused |

### On a branch

A repository that takes the style up has more to mend than one branch should. `tool/plumb-diff` tells what the branch answers for:

```
plumb-diff check <base>   tells what is found in the files that differ from where HEAD left <base>,
                          and what is found anywhere else that was not found there
plumb-diff fix <base>     mends those files first
```

Paths alone would not do. A finding stands at the place that is wrong, and a change can make a place wrong that it did not touch: a file put into a folder of folders is found at the folders beside it.

It is a script that runs `plumb`, both on `PATH`, and it exits as `plumb` does. It takes `--plugin <program>` as `plumb` does, and with `fix` `--allow-untracked`, and hands them on. A file that was moved and not changed is not one that differs, and what was found at its old place, or at that of a folder moved whole, is not new. A file that is new on the branch has to be added before `fix`, or allowed. It reads the older state in a worktree of its own, so what is being worked on is left as it is.

## Configure

`plumb.toml`, in any folder of the repository. All of it can be left out.

```toml
# The folder of each unit of the program, such as a target. What is in one is arranged by its own concepts.
source_roots = ["package/Sources/*", "package/Tests/*"]

# The plugins it is judged with, by their names. A command that is not handed one of them judges nothing.
plugins = ["jsilver", "app-rules"]

# Files to pass over, as if they were not there.
ignored = ["package/Sources/Generated/**"]

[rules.sibling-cycle]
enabled = true

# The values of a rule are given whole.
[rules.specification-citation]
prefix = "APP"
folders = ["spec", "test/conformance"]

[rules.trailing-comma]
enabled = false
reason = "the formatter writes them"

# Where a rule does not hold. With `regex` only the lines it matches are meant.
[[exceptions]]
rule = "folder-kind"
path = "package/Sources/App/Page/Leaf"
reason = "it goes with the next version"

[[exceptions]]
rule = "force-unwrap"
path = "package/Sources/App/Accessibility/**"
regex = 'as! AX\w+'
reason = "the compiler refuses `as?` to a type of CoreFoundation"

# A rule of this repository alone: no line of the files matches the regular expression.
[custom_rules.no-print]
severity = "error"
path = "package/Sources/**"
regex = '\bprint\('
message = "this is printed and not logged; write it with `Logger`"
reason = "what is printed is lost where nobody watches the terminal"
found_in = ['print("ready")']
not_found_in = ['logger.info("ready")']
```

It holds in its folder and in everything below. For each rule the nearest configuration that sets it is the one in force, and `enabled = true` brings back its standard, what it judges by where nothing sets it. Source roots, ignored files, exceptions, custom rules and plugins of all configurations hold together. Every path is written from the folder the file is in, without a `./` before it. In a pattern `*` is any part of one name and `**` any number of names.

A regular expression is one that Swift's `Regex` reads, and matches any part of a line, in an exception as in a custom rule. An exception with one hides every finding at a line it matches, and none that has no line.

A custom rule is one that a line of text tells. `reason`, `found_in` and `not_found_in` may be left out. The rule is held to the examples it has at every run: each line of `found_in` is matched, and none of `not_found_in` is. It judges the files that `path` matches, but for the configuration that writes it, and from there on it is a rule like any other: `plumb rule` shows it, a setting disables it, and an exception hides what it finds. It has a name of its own, and only its configuration and those below know it. A sentence that a line does not tell takes [a plugin](#write-a-plugin).

What a configuration has wrong is refused, with its place, and nothing is judged. An exception that hides nothing and an ignored pattern that matches nothing are told as unused. The severity of a rule is not for a repository to set.

The files are those git tracks and those it neither tracks nor ignores. A symbolic link is none of them, and a repository inside this one is its own.

## The style of JSilver

`swift build` builds `plumb-jsilver` beside `plumb`: the rules that plumb's owner keeps, on the layout of a Swift package, its files, names and comments, on prose, and on the titles of commits. It is a plugin like any other, and plumb knows nothing of it.

```
plumb rule --plugin .build/release/plumb-jsilver              lists its rules
plumb rule folder-kind --plugin .build/release/plumb-jsilver  shows one
```

A repository that keeps it has `plugins = ["jsilver"]` in its `plumb.toml`.

A commit is at `commit:<hash>`, and every commit that leads to `HEAD` is judged. In a repository that takes the style up late, `plumb-diff` tells those of the branch alone, which can still be mended. A shallow clone, as a build server often makes, has its history unread; clone it whole there.

## Add a rule

A rule is one sentence of a style, as a function from a subject to the places where the sentence is false. It is one file:

```swift
//
//  Semicolon.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct Semicolon: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "semicolon",
        sentence: "No statement or declaration has a semicolon after it.",
        reason: "The end of the line ends the statement. A semicolon says it again, or puts two on one line.",
        severity: .error,
        examples: [
            Example(
                ["Page.swift": "let width = 1;\nlet height = 1; let depth = 1"],
                findings: [Location("Page.swift", line: 1), Location("Page.swift", line: 2)],
                fixed: ["Page.swift": "let width = 1\nlet height = 1; let depth = 1"]
            ),
            Example(["Page.swift": "let text = \";\" // ;"])
        ]
    )

    static let standard: Semicolon? = Semicolon()

    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate)
            .filter { $0.tokenKind == .semicolon }
            .map { semicolon in
                let edit = TextEdit(path: file.path, range: file.range(of: semicolon), replacement: "")

                return Finding(
                    file.location(of: semicolon),
                    "a statement ends with its line; take the semicolon out, and give what follows a line of its own",
                    fix: isLast(semicolon, in: file) ? Fix([edit]) : nil
                )
            }
    }

    // MARK: - Private
    /// Whether nothing but a comment follows `token` on its line.
    private func isLast(_ token: TokenSyntax, in file: SwiftFile) -> Bool {
        guard let next = token.nextToken(viewMode: .sourceAccurate), next.tokenKind != .endOfFile else { return true }

        return file.line(of: next) > file.line(of: token)
    }
}
```

and one line in the list of its style, here `Sources/JSilverStyle/Style/Style+JSilver.swift`. The rule of that name in the package also parts two statements on one line, and passes over a semicolon that Swift needs. The tests hold every rule in the list to its examples, and fail one that has no example with a finding or none without, or an example with nothing for the rule to judge. An example that needs source roots or values has a `configuration`, the text of its `plumb.toml`.

A finding has a fix where the rule is an error, one text alone is right, and the file that the subject is shows which. The fix edits that file and no other.

What a rule looks at is the type its function takes:

| Subject | |
|---|---|
| `File` | a file of any kind: its path, its bytes, its text and lines where it is text |
| `Folder` | any folder of the repository, what is right below it and the folder around it. One outside every source root has no `root`, and a rule on how folders are arranged passes it by |
| `SourceFile` | a source file of any language: its text, comments with and without their markers, declared names and the files it depends on |
| `ModuleGraph` | the folders side by side in one folder of a source root, and which depends on which |
| `SwiftFile` | a Swift file, its syntax tree and whether it is of the tests |
| `SwiftOutline` | the types and the extensions a Swift file writes, and whether it is a script |
| `SwiftType` | a type, its members, its marks and the names of what it inherits |
| `SwiftDeclaration` | a type with its extensions, wherever they are, and what conforms to it where it is a protocol |
| `SwiftMemberUsage` | a function or a property of a type, and where the repository names and changes it |
| `SwiftFolder` | a folder with Swift files right below it, and the types they declare |
| `SwiftName` | a name a Swift file introduces: its words, what it is the name of and the type it is a member of |
| `SwiftAccess` | an access level that is written, what it is on and the type or extension around that |
| `SwiftInterface` | the public types of one source root, and which of them each one names in public |
| `SwiftComment` | a comment of a Swift file and what it stands above |
| `SwiftString` | a string literal of a Swift file and what it is handed to |
| `SwiftPackage` | a Swift package by its folders: its targets, those of tests, and the file each starts in |
| `SwiftTest` | a test of swift-testing, its title and the comments in its body |
| `SwiftSuite` | a type of the tests with tests in it, by an extension or not, or the `Suite` attribute |
| `SwiftTestFile` | a Swift file of the tests: whether a test is in it or beside it, what else it declares, and the files that use its types |
| `MarkdownFile` | a Markdown file, its blocks, such as its paragraphs, those in lists and quotes included, and the files beside it |

The stored properties of a rule are the values a repository can give, under keys in snake case. They are `let` without a default value; what the style gives is in `standard`, which is nil where the sentence means nothing until a repository gives the values. A `Path` among them is written from the folder of the configuration.

## Write a plugin

A plugin is a program with rules: a style that many repositories keep, or the few sentences of one that no line of text tells. `plumb` is handed the program and asks it which rules it has and what they find. It starts no program but `git` and those it is handed.

A plugin in Swift is a package, here in the folder `rules` of a repository with a checkout of this one beside it. The files are without the headers and the marks that the style of JSilver asks for. `rules/Package.swift`:

```swift
// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "rules",
    platforms: [
        .macOS(.v15)
    ],
    dependencies: [
        .package(path: "../../plumb")
    ],
    targets: [
        .executableTarget(
            name: "AppRules",
            dependencies: [
                .product(name: "Lint", package: "plumb"),
                .product(name: "LintPlugin", package: "plumb")
            ]
        ),
        .testTarget(name: "AppRulesTests", dependencies: ["AppRules", .product(name: "Lint", package: "plumb")])
    ]
)
```

`rules/Sources/AppRules/AppRules.swift`, its name and its style, the languages and the rules:

```swift
import Lint
import LintPlugin

@main
struct AppRules: Plugin {
    let name: RuleName = "app-rules"
    let style = Style(languages: [], rules: [ResponsePair.self])
}
```

`rules/Sources/AppRules/ResponsePair.swift`, [a rule](#add-a-rule) like any other:

```swift
import Lint

struct ResponsePair: Rule {
    static let description = RuleDescription(
        name: "response-pair",
        sentence: "Every `.request.json` has the `.response.json` of its name beside it.",
        reason: "A request with no answer written down is sent by no test.",
        severity: .error,
        examples: [
            Example(["api/login.request.json": "{}"], findings: [Location("api/login.request.json")]),
            Example(["api/login.request.json": "{}", "api/login.response.json": "{}"])
        ]
    )

    static let standard: ResponsePair? = ResponsePair()

    func findings(in folder: Folder) -> [Finding] {
        folder.files.filter { $0.name.hasSuffix(".request.json") }.compactMap { request in
            let name = request.name.replacing(".request.json", with: ".response.json")
            guard !folder.files.contains(folder.path.appending(name)) else { return nil }

            return Finding(Location(request), "there is no `\(name)`; write down what is answered")
        }
    }
}
```

`rules/Tests/AppRulesTests/AppRulesTests.swift` holds its rules to their examples:

```swift
@testable import AppRules
import Lint
import Testing

@Test("Every rule holds to its examples")
func holdsExamples() throws {
    let failures = try ExampleVerifier(style: AppRules().style).failures()

    #expect(failures.isEmpty)
}
```

It is built once and handed over from then on:

```
swift test --package-path rules
swift build -c release --package-path rules

plumb check --plugin rules/.build/release/AppRules
```

With `plugins = ["app-rules"]` in a `plumb.toml` the repository says that it is not judged without it. A rule on the syntax of Swift has `SwiftLanguage()` among the languages and `LintSwift` among the dependencies. A style may take the rules of another and add to them, as `Style(languages: Style.jsilver.languages, rules: Style.jsilver.rules + [MyRule.self])` does with the library `JSilverStyle`. No two plugins of a run have a rule of one name. What a plugin prints goes to the standard error.

A plugin may be written in any language: it is a program that reads one question in JSON and writes one answer. [PLUMB-20](spec/PLUMB-20/SPEC.md#the-exchange) has the three questions.

## Build a tool of your own

`Lint` knows no language and no style. A package that depends on `LintCommandLine` makes a tool with a style in it, which judges by that style with nothing handed to it:

```swift
let style = Style(languages: [], rules: [MyRule.self])
let result = CommandRunner(name: "my-lint", style: style).run(arguments, in: folder)
```

`ExampleVerifier(style: style).failures()` holds it to its examples in a test. A rule on the syntax tree imports `SwiftSyntax`, so its package depends on the same major version of swift-syntax as this one, 604.

What a repository holds beside its files is a `RepositoryContent`: a type that reads itself from the folder. A subject asks the repository for it, and the engine stays as it is.
