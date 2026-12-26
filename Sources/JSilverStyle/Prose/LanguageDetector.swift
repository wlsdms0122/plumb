//
//  LanguageDetector.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

/// Tells prose in a language of other letters than Latin ones, such as Korean, from English that names a word of it.
struct LanguageDetector {
    // MARK: - Property
    private let reader = WordReader()
    
    // MARK: - Initializer
    // MARK: - Public
    /// Whether most words of `lines` are of another script, and enough of them for a sentence. Quotations aside.
    func isForeign(_ lines: [String]) -> Bool {
        let words = reader.words(in: lines).map(\.text).filter { $0.contains(where: \.isLetter) }
        let foreign = words.map { $0.unicodeScalars.filter(isForeign).count }.filter { $0 > 0 }
        
        return foreign.count >= 3 && foreign.count * 2 > words.count && foreign.filter { $0 > 1 }.count >= 2
    }
    
    // MARK: - Private
    /// A letter past those of Latin and Greek. A jamo by itself is named, as a key is, and is no word.
    private func isForeign(_ scalar: Unicode.Scalar) -> Bool {
        scalar.value > 0x3FF && scalar.properties.isAlphabetic && !(0x3130 ... 0x318F).contains(scalar.value)
            && !(0x1D00 ... 0x2BFF).contains(scalar.value) && scalar.value < 0x1D400
    }
}
