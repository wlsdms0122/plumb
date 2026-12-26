//
//  AwkwardWord.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintMarkdown

struct AwkwardWord: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "awkward-word",
        sentence: "No document has a word of `words`, each of which has one that people say in its place.",
        reason: """
            A term translated by whoever writes is known to nobody else, and the reader has to work out which one it \
            stands for. A rare word that comes back again and again reads as a habit and not as a choice.
            """,
        limitation: """
            It knows the words it is given. One of them can be right where it means something else, so this is a \
            warning. A word is found with a particle after it, and not inside another word.
            """,
        severity: .warning,
        examples: [
            Example(
                ["document/Guide.md": "# 안내\n\n글자 둘레를 비운다.\n\n번역은 낮춤 단계에서 끝난다.\n"],
                findings: [Location("document/Guide.md", line: 3), Location("document/Guide.md", line: 5)]
            ),
            Example(
                ["document/Guide.md": "# Guide\n\nWe utilize the page.\n"],
                configuration: "[rules.awkward-word.words]\nutilize = \"use\"",
                findings: [Location("document/Guide.md", line: 3)]
            ),
            Example([
                "document/Guide.md": "# 안내\n\n글자 주변을 비운다. `둘레` 는 쓰지 않는다.\n\n둘레길을 따라 걷는다.\n"
            ])
        ]
    )
    
    static let standard: AwkwardWord? = AwkwardWord(words: [
        "둘레": "주변",
        "꾸러미": "번들",
        "낮춤": "lowering",
        "상수 접기": "constant folding",
        "뜨거운 경로": "핫 패스"
    ])
    
    /// What to say in place of each word.
    let words: [String: String]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: MarkdownFile) -> [Finding] {
        let finder = PhraseFinder(words.keys.sorted().flatMap { word in [word] + particles.map { word + $0 } })
        
        return file.paragraphs.flatMap { paragraph in
            let read = WordReader().words(in: paragraph.lines.map(\.text))
            
            return finder.matches(in: read).compactMap { match in
                words.first { match.phrase.hasPrefix($0.key) }.map { word, plain in
                    Finding(
                        Location(file.path, line: paragraph.lines[read[match.index].line].number),
                        "`\(word)`; people say `\(plain)`"
                    )
                }
            }
        }
    }
    
    // MARK: - Private
    /// What a noun of Korean has after it in one word.
    private var particles: [String] {
        [
            "가", "이", "는", "은", "를", "을", "의", "에", "에서", "에는", "로", "으로", "와", "과", "도", "만", "까지", "부터",
            "이다", "다", "이고", "고", "라", "이라"
        ]
    }
}
