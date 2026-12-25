//
//  NameSplitter.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

/// Takes a name apart into its words, in small letters: `max`, `url` and `length` for `maxURLLength`.
///
/// A word begins at a capital that follows a small letter or a digit, or that a small letter follows. What is no letter
/// is in none.
struct NameSplitter {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    func words(in name: String) -> [String] {
        let characters = Array(name)
        var words: [String] = []
        var word = ""
        for (index, character) in characters.enumerated() {
            let previous = index > 0 ? characters[index - 1] : nil
            let next = index + 1 < characters.count ? characters[index + 1] : nil
            let isBeforeWord = next?.isLowercase == true && !isPlural(characters.dropFirst(index + 1))
            let isStart = character.isUppercase && (previous?.isUppercase != true || isBeforeWord)
            if isStart || !character.isLetter {
                words.append(word)
                word = ""
            }
            if character.isLetter {
                word += character.lowercased()
            }
        }
        
        return (words + [word]).filter { !$0.isEmpty }
    }
    
    // MARK: - Private
    /// Whether what follows a capital is the `s` of several, as in `pageIDs`, and no word goes on from it.
    private func isPlural(_ rest: ArraySlice<Character>) -> Bool {
        rest.first == "s" && rest.dropFirst().first?.isLowercase != true
    }
}
