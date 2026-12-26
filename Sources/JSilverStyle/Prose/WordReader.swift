//
//  WordReader.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

/// Cuts prose into words. What is quoted is not the words of the one who writes, so a quotation or a piece of code is
/// one empty word.
struct WordReader {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    func words(in lines: [String]) -> [Word] {
        let text = Array(lines.joined(separator: "\n"))
        var words: [Word] = []
        var current = ""
        var line = 0
        var index = 0
        while index < text.count {
            let character = text[index]
            if let end = quotationEnd(in: text, from: index) {
                add(&current, at: line, to: &words)
                words.append(Word(text: "", line: line, endsClause: false))
                line += text[index ... end].count(where: \.isNewline)
                index = end + 1
                continue
            }
            if character.isWhitespace || character == "—" {
                add(&current, at: line, to: &words)
            } else {
                current.append(character)
            }
            if character.isNewline {
                line += 1
            }
            index += 1
        }
        add(&current, at: line, to: &words)
        
        return words
    }
    
    // MARK: - Private
    /// Where the quotation that opens at `start` closes, or none where nothing opens or it never does.
    private func quotationEnd(in text: [Character], from start: Int) -> Int? {
        switch text[start] {
        case "`", "\"": text[(start + 1)...].firstIndex(of: text[start])
        case "“": text[(start + 1)...].firstIndex(of: "”")
        default: nil
        }
    }
    
    private func add(_ current: inout String, at line: Int, to words: inout [Word]) {
        defer { current = "" }
        
        let start = current.drop { !isPart($0) }
        guard let last = start.lastIndex(where: { isPart($0) || "+#".contains($0) }) else { return }
        
        words.append(Word(
            text: String(start[...last]),
            line: line,
            endsClause: start[start.index(after: last)...].contains { ".,;:!?)".contains($0) }
        ))
    }
    
    private func isPart(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }
}
