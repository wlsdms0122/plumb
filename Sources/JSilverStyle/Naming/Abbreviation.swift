//
//  Abbreviation.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct Abbreviation: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "abbreviation",
        sentence: "No word of a name is cut short, but for those of `allowed`.",
        reason: """
            Whoever reads a word that is cut short has to put the rest back, each time. One that has become a word \
            itself, as `id` has, costs nothing.
            """,
        limitation: """
            Only the words of a list are known to be cut short. The labels of a tuple are not looked at, nor is a name \
            an override takes or a key of what is coded: a case of `CodingKeys`, and a stored property of a `Codable` \
            type without them.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/PageParams.swift": """
                        struct PageParams {
                            let maxIdx: Int

                            func turn(to dst: Int) {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/PageParams.swift", line: 1),
                    Location("Sources/App/Page/PageParams.swift", line: 2),
                    Location("Sources/App/Page/PageParams.swift", line: 4)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        enum CodingKeys: String, CodingKey {
                            case identifier = "id"
                            case desc
                        }

                        let id: Int
                        let proResDepth: Int
                        let parameters = "params"
                    }
                    """,
                "Sources/App/Page/Leaf.swift": "struct Leaf: Codable {\n    let ref: String\n}"
            ]),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page: Codable {
                            enum CodingKeys: CodingKey { case desc }

                            let desc: String
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 4)]
            ),
            Example(
                ["Sources/App/Page/Page.swift": "let ref = 1\nlet dir = 1"],
                configuration: "[rules.abbreviation]\nallowed = [\"ref\"]",
                findings: [Location("Sources/App/Page/Page.swift", line: 2)]
            )
        ]
    )
    
    static let standard: Abbreviation? = Abbreviation(allowed: [])
    
    /// What each word that is cut short stands for.
    private static let words = [
        "addr": "address",
        "arg": "argument",
        "args": "arguments",
        "assoc": "association",
        "asst": "assistant",
        "attr": "attribute",
        "attrs": "attributes",
        "avg": "average",
        "bg": "background",
        "btn": "button",
        "buf": "buffer",
        "calc": "calculate",
        "cfg": "configuration",
        "char": "character",
        "chars": "characters",
        "cmd": "command",
        "cnt": "count",
        "col": "column",
        "cols": "columns",
        "conf": "configuration or confidence",
        "conn": "connection",
        "coord": "coordinate",
        "coords": "coordinates",
        "ctrl": "control",
        "ctx": "context",
        "cur": "current",
        "curr": "current",
        "decl": "declaration",
        "decls": "declarations",
        "dedup": "deduplicate",
        "def": "definition",
        "del": "delete",
        "dep": "dependency",
        "deps": "dependencies",
        "desc": "description",
        "dest": "destination",
        "dict": "dictionary",
        "dir": "directory",
        "dirs": "directories",
        "doc": "document",
        "docs": "documents",
        "dst": "destination",
        "elem": "element",
        "elems": "elements",
        "env": "environment",
        "err": "error",
        "errs": "errors",
        "evt": "event",
        "exe": "executable",
        "expr": "expression",
        "exprs": "expressions",
        "ext": "extension",
        "fmt": "format",
        "fn": "function",
        "freq": "frequency",
        "ident": "identifier",
        "idx": "index",
        "img": "image",
        "impl": "implementation",
        "iter": "iterator",
        "lang": "language",
        "lat": "latitude",
        "len": "length",
        "lib": "library",
        "loc": "location",
        "lon": "longitude",
        "mem": "memory",
        "mgr": "manager",
        "misc": "miscellaneous",
        "msg": "message",
        "msgs": "messages",
        "nav": "navigation",
        "num": "number",
        "nums": "numbers",
        "obj": "object",
        "objs": "objects",
        "op": "operation",
        "ops": "operations",
        "opt": "option",
        "opts": "options",
        "orig": "original",
        "param": "parameter",
        "params": "parameters",
        "pkg": "package",
        "pos": "position",
        "prefs": "preferences",
        "prev": "previous",
        "proc": "process",
        "ptr": "pointer",
        "qty": "quantity",
        "rand": "random",
        "ref": "reference",
        "refs": "references",
        "req": "request",
        "resp": "response",
        "ret": "result",
        "sched": "schedule",
        "sec": "seconds",
        "secs": "seconds",
        "seg": "segment",
        "seq": "sequence",
        "sess": "session",
        "sig": "signal or signature",
        "src": "source",
        "stmt": "statement",
        "str": "string",
        "svc": "service",
        "sym": "symbol",
        "tbl": "table",
        "temp": "temporary or temperature",
        "tmp": "temporary",
        "tmpl": "template",
        "util": "utility",
        "utils": "utilities",
        "val": "value",
        "vals": "values",
        "vec": "vector",
        "vocab": "vocabulary",
        "wf": "workflow"
    ]
    
    /// The words the repository writes short, in small letters.
    let allowed: [String]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in name: SwiftName) -> [Finding] {
        guard !name.isCodingKey, !name.isInherited else { return [] }
        
        let short = name.words.filter { !allowed.contains($0) }.compactMap { word in
            Self.words[word].map { "`\(word)` for \($0)" }
        }
        guard !short.isEmpty else { return [] }
        
        return [Finding(
            name.location,
            """
            `\(name.text)` has \(short.joined(separator: " and ")); write the whole word\
            \(CodingAdvice().text(for: name))
            """
        )]
    }
    
    // MARK: - Private
}
