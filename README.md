# plumb

Reads a repository without running it and points at each place that departs from a style.

```
$ plumb check
package/Sources/App/Page/Leaf: error: `Page` holds sources, so it is a module and `Leaf` cannot be in it; put them side by side [folder-kind]
package/Sources/App/Page/Page.swift:14: error: no item follows this comma; take it out [trailing-comma]
package/Package.swift: unrooted
specification-citation: judged 0 of 41, 0 hidden
2 errors, 0 warnings, 0 unused, 0 unread, 0 ignored
```

What is wrong comes first, then what the silence about the rest is worth: what could not be read, which source stands in no source root, and which rule did not judge everything of its kind. A rule with no line judged all of it.

## Run

```
swift build -c release --package-path package

plumb check [path ...] [--json]   tells what is found
plumb fix [path ...]              mends what can be mended and tells the rest
plumb rule [name [path]]          lists the rules, or shows one, and with a path the setting in force there
```

The repository is the one around the folder it is run in. A path narrows what is told, never what is read: a circle of modules is seen from the whole repository or not at all.

| Exit status | |
|---|---|
| 0 | no error, and nothing unused |
| 1 | an error, or something in a configuration that nothing answers to |
| 2 | something could not be read or written, or the command was refused |

## Configure

`lint.toml`, in any folder of the repository. All of it can be left out.

```toml
# The folder of each unit of the program, such as a target. What is in one is arranged by its own concepts.
source_roots = ["package/Sources/*", "package/Tests/*"]

# Files to pass over, as if they were not there.
ignored = ["package/Sources/Generated/**"]

[rules]
sibling-cycle = "standard"

# The values of a rule are given whole.
[rules.specification-citation]
prefix = "APP"
folders = ["spec", "test/conformance"]

[rules.trailing-comma]
off = "the formatter writes them"

# Where a rule does not hold. With `text` only the lines that read so are meant.
[[exclusions]]
rule = "folder-kind"
path = "package/Sources/App/Page/Leaf"
reason = "it goes with the next version"
```

It holds in its folder and in everything below. For each rule the nearest configuration that sets it is the one in force, and `"standard"` brings back what the style says. Source roots, ignored files and exclusions of all configurations hold together. Every path is written from the folder the file is in, without a `./` before it. In a pattern `*` is any part of one name and `**` any number of names.

What a configuration has wrong is refused, with its place, and nothing is judged. An exclusion that hides nothing and an ignored pattern that matches nothing are told as unused. The severity of a rule is not for a repository to set.

The files are those git tracks and those it neither tracks nor ignores. A symbolic link is none of them, and a repository inside this one is its own.

## Add a rule

A rule is one sentence of the style, as a function from a subject to the places where the sentence is false. It is one file:

```swift
//
//  Semicolon.swift
//  LintStyle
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
        sentence: "No line ends with a semicolon.",
        reason: "The end of the line ends the statement. A semicolon says it again.",
        severity: .error,
        examples: [
            Example(
                ["Page.swift": "let width = 1;\nlet height = 1"],
                findings: [Location("Page.swift", line: 1)],
                fixed: ["Page.swift": "let width = 1\nlet height = 1"]
            ),
            Example(["Page.swift": "let text = \";\" // ;\nlet width = 1; let height = 1"])
        ]
    )

    static let standard: Semicolon? = Semicolon()

    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate)
            .filter { $0.tokenKind == .semicolon && isLast($0, in: file) }
            .map { semicolon in
                Finding(
                    file.location(of: semicolon),
                    "the line ends the statement; take the semicolon out",
                    fix: Fix([TextEdit(path: file.path, range: file.range(of: semicolon), replacement: "")])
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

and one line in the list, `package/Sources/LintStyle/Style/Style+JSilver.swift`. The tests hold every rule in the list to its examples, and fail one that has no example with a finding or none without, or an example with nothing for the rule to judge. An example that needs source roots or values has a `configuration`, the text of its `lint.toml`.

A finding has a fix where the rule is an error, one text alone is right, and the file that the subject is shows which. The fix edits that file and no other.

What a rule looks at is the type its function takes:

| Subject | |
|---|---|
| `File` | a file of any kind: its path, its bytes, its text and lines where it is text |
| `Folder` | any folder of the repository, what is right below it and the folder around it. One outside every source root has no `root`, and a rule on how folders are arranged passes it by |
| `SourceFile` | a source file of any language: its text, comments with and without their markers, declared names and the files it depends on |
| `ModuleGraph` | the folders side by side in one folder of a source root, and which depends on which |
| `SwiftFile` | a Swift file and its syntax tree |
| `SwiftType` | a type and its marks |

The stored properties of a rule are the values a repository can give, under keys in snake case. They are `let` without a default value; what the style gives is in `standard`, which is nil where the sentence means nothing until a repository gives the values. A `Path` among them is written from the folder of the configuration.

## Use another style

`Lint` knows no language and no style. A package that depends on `LintCommandLine` makes a tool of its own rules, or of these and more:

```swift
let style = Style(languages: Style.jsilver.languages, rules: Style.jsilver.rules + [MyRule.self])
let result = CommandRunner(name: "my-lint", style: style).run(arguments, in: folder)
```

`ExampleVerifier(style: style).failures()` holds it to its examples in a test. A rule on the syntax tree imports `SwiftSyntax`, so its package depends on the same major version of swift-syntax as this one, 604.

What a repository holds beside its files is a `RepositoryContent`: a type that reads itself from the folder. A subject asks the repository for it, and the engine stays as it is.
