//
//  ToolSignatureReader.swift
//  JSilverStyle
//
//  Created by JSilver on 12/27/26.
//

/// Reads whether a line is signed by a tool, as the maker of what the line stands in.
struct ToolSignatureReader {
    // MARK: - Property
    /// The first word of the name of each, in small letters.
    static let tools: Set<String> = [
        "ai", "aider", "anthropic", "chatgpt", "claude", "codex", "copilot", "cursor", "devin", "gemini", "gpt",
        "openai", "windsurf"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    /// The tool that `text` is the signature of, and whether something such as a date follows it.
    func signature(in text: String) -> (tool: String, isDetailed: Bool)? {
        let words = text.split { $0.isWhitespace || "[]()*_`".contains($0) }
            .drop { !$0.contains(where: \.isLetter) }
        guard
            let start = openingLength(of: words.map { $0.lowercased() }),
            let name = words.dropFirst(start).first
        else { return nil }
        
        let tool = name.prefix(while: \.isLetter)
        let isWhole = !name.dropFirst(tool.count).contains(where: \.isLetter)
        guard isWhole, Self.tools.contains(tool.lowercased()) else { return nil }
        
        let rest = Array(words.dropFirst(start + 1))
        // The names of a product go on after the first word: `Claude Code`, `GitHub Copilot`.
        let details = rest.drop { ["code", "agent", "cli", "opus", "sonnet", "haiku"].contains(bare($0)) }
        
        return details.allSatisfy(isDetail) ? (String(tool), !details.isEmpty) : nil
    }
    
    // MARK: - Private
    /// How many words say that a maker follows, or none where they do not.
    private func openingLength(of words: [String]) -> Int? {
        let makings = ["authored", "built", "coded", "created", "generated", "implemented", "made", "written"]
        guard let first = words.first else { return nil }
        guard !["co-authored-by:", "author:", "generated-by:"].contains(first) else { return 1 }
        
        return makings.contains(first) && words.count > 1 && ["by", "with", "using"].contains(words[1]) ? 2 : nil
    }
    
    /// Whether `word` can follow a name in a signature: a date and what leads to it, a version, an address or a link.
    private func isDetail(_ word: Substring) -> Bool {
        word == "on" || word.contains(where: \.isNumber) || word.contains("@") || word.contains("//")
            || !word.contains(where: \.isLetter)
    }
    
    private func bare(_ word: Substring) -> String {
        word.filter(\.isLetter).lowercased()
    }
}
