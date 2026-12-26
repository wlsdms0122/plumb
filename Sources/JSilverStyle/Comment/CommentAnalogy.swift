//
//  CommentAnalogy.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct CommentAnalogy: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "comment-analogy",
        sentence: "A comment does not explain the code by another programming language.",
        reason: """
            Whoever does not know the other language learns nothing from it, and whoever does brings along what is not \
            true here.
            """,
        limitation: """
            It looks for the name of a language near a word that compares, such as `like`. Where the code of the file \
            names the language too, it is what the code is about, and nothing is found.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        /// Like a header in C++, it holds no code.
                        struct Page {
                            /// Freed at the end of the scope, as Rust does.
                            let text: String
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    /// Told to JavaScript when the page is turned.
                    struct Page {
                        /// Like every value in Swift, it is copied.
                        let text: String
                    }
                    """,
                "Sources/App/Script/Script.swift": """
                    /// A number as JavaScript has it, like a double in Swift.
                    struct Script {
                        let javaScriptValue: Double
                    }
                    """
            ])
        ]
    )
    
    static let standard: CommentAnalogy? = CommentAnalogy()
    
    private static let languages: Set<String> = [
        "C", "C#", "C++", "Clojure", "Dart", "Elixir", "Erlang", "Go", "Golang", "Haskell", "Java", "JavaScript",
        "Kotlin", "Lisp", "OCaml", "Objective-C", "PHP", "Perl", "Python", "Ruby", "Rust", "Scala", "Swift",
        "TypeScript"
    ]
    private static let comparisons: Set<String> = [
        "like", "unlike", "similar", "equivalent", "counterpart", "analogous", "akin", "cf", "mirrors", "same"
    ]
    /// The languages of the files of each extension, which are not others there.
    private static let own: [String: Set<String>] = [
        "swift": ["Swift"],
        "js": ["JavaScript"],
        "ts": ["TypeScript", "JavaScript"],
        "tsx": ["TypeScript", "JavaScript"],
        "py": ["Python"]
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        let own = file.path.fileExtension.flatMap { Self.own[$0] } ?? []
        
        return file.comments.compactMap { comment in
            let words = WordReader().words(in: comment.texts)
            let found = words.indices.first { index in
                guard let language = language(words[index]), !own.contains(language) else { return false }
                
                return isCompared(at: index, in: words) && !isSubject(language, of: file)
            }
            
            return found.map { index in
                Finding(
                    Location(file.path, line: comment.line + words[index].line),
                    "it explains the code by \(words[index].text); say what the code does in its own terms"
                )
            }
        }
    }
    
    // MARK: - Private
    private func language(_ word: Word) -> String? {
        let ending = ["'s", "’s"].first(where: word.text.hasSuffix) ?? ""
        let name = String(word.text.dropLast(ending.count))
        
        return Self.languages.contains(name) ? name : nil
    }
    
    /// Whether a word of the same clause before the one at `index` compares, or the language is what does it: "as Rust
    /// does".
    private func isCompared(at index: Int, in words: [Word]) -> Bool {
        let before = words[..<index].suffix(5).reversed().prefix { !$0.endsClause }.map { $0.text.lowercased() }
        let after = index + 1 < words.count && !words[index].endsClause ? words[index + 1].text.lowercased() : ""
        
        return before.contains(where: Self.comparisons.contains)
            || before.first == "in" && before.dropFirst().first == "as"
            || before.first == "as" && ["does", "do", "has", "calls"].contains(after)
    }
    
    /// Whether the file names `language` outside its comments.
    private func isSubject(_ language: String, of file: SourceFile) -> Bool {
        let name = language.lowercased()
        let mentions = file.text.lowercased().ranges(of: name).count
        let comments = file.comments.flatMap(\.lines).map { $0.lowercased().ranges(of: name).count }.reduce(0, +)
        
        // The name of one or two letters is in too many words to tell anything.
        return name.count > 2 && mentions > comments
    }
}
