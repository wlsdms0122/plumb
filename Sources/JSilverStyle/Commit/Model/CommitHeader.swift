//
//  CommitHeader.swift
//  JSilverStyle
//
//  Created by JSilver on 12/27/26.
//

/// The title of a commit, read in its parts: `[KEY-1] ✨ feat(Page): add a page`.
struct CommitHeader {
    // MARK: - Property
    let emoji: Substring
    let type: Substring
    let summary: Substring
    /// The title without the key of an issue before it.
    let text: Substring
    
    // MARK: - Initializer
    /// Fails where `title` is not of the form.
    init?(_ title: String) {
        let form = #/
            (?: \[ [^\[\]\s]+ \] \x20 )?
            (?<text>
                (?<emoji> [^\s\w(){}\[\]:]+ ) \x20
                (?<type> [a-z]+ ) \( [^()\s]* \) : \x20
                (?<summary> \S .* )
            )
            /#
        guard let match = title.wholeMatch(of: form) else { return nil }
        
        emoji = match.emoji
        type = match.type
        summary = match.summary
        text = match.text
    }
    
    // MARK: - Public
    // MARK: - Private
}
