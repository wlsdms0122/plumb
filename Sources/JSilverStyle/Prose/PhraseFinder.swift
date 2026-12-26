//
//  PhraseFinder.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

/// Finds phrases in words, whatever line a word of them is on. A `~` at the end of a phrase stands for the rest of the
/// word, as the particle after a noun in Korean.
struct PhraseFinder {
    private struct Phrase {
        /// Its place among the phrases that are given.
        let order: Int
        let text: String
        let words: [Substring]
    }
    
    // MARK: - Property
    /// The phrases whose first word is whole, by that word.
    private let phrases: [String: [Phrase]]
    /// Those whose first word may go on.
    private let openPhrases: [Phrase]
    
    // MARK: - Initializer
    init(_ phrases: [String]) {
        let phrases = phrases.enumerated().map { order, text in
            Phrase(order: order, text: text, words: text.split(separator: " "))
        }
        self.phrases = Dictionary(grouping: phrases.filter { $0.words.first?.hasSuffix("~") == false }) { phrase in
            phrase.words.first.map(String.init) ?? ""
        }
        self.openPhrases = phrases.filter { $0.words.first?.hasSuffix("~") == true }
    }
    
    // MARK: - Public
    /// Each phrase found, and the index of its first word. One is not found across the end of a clause.
    func matches(in words: [Word]) -> [(phrase: String, index: Int)] {
        let texts = words.map { $0.text.lowercased() }
        
        return texts.indices.flatMap { index in
            ((phrases[texts[index]] ?? []) + openPhrases)
                .filter { isAt(index, $0.words, in: words, texts) }
                .sorted { $0.order < $1.order }
                .map { ($0.text, index) }
        }
    }
    
    // MARK: - Private
    private func isAt(_ index: Int, _ phrase: [Substring], in words: [Word], _ texts: [String]) -> Bool {
        guard index + phrase.count <= words.count else { return false }
        guard words[index ..< index + phrase.count - 1].allSatisfy({ !$0.endsClause }) else { return false }
        
        return zip(phrase, texts[index...]).allSatisfy { part, text in
            part.hasSuffix("~") ? text.hasPrefix(part.dropLast()) : text == part
        }
    }
}
