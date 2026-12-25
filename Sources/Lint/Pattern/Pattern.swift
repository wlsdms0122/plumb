//
//  Pattern.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The places a configuration names at once: `Parser/**`. It is matched from the folder the configuration stands in.
struct Pattern: Hashable, CustomStringConvertible {
    private enum Part: Hashable {
        /// Any number of names, or none.
        case names
        case name([Piece])
    }
    
    private enum Piece: Hashable {
        /// Any characters of one name, or none.
        case run
        case character(Character)
    }
    
    private enum Form: Hashable {
        case path([Part])
        /// The place of something that is no file, written exactly.
        case content
    }
    
    // MARK: - Property
    /// As it is written.
    let text: String
    private let form: Form
    
    var isContent: Bool { form == .content }
    
    var description: String { text }
    
    // MARK: - Initializer
    /// None where `text` is no pattern: a name in it is empty, `.` or `..`. The `./` before what would read as the
    /// place of a content is no name.
    init?(_ text: String) {
        self.text = text
        guard !Place.isContent(text) else {
            form = .content
            return
        }
        guard text != "." else {
            form = .path([])
            return
        }
        
        let path = text.hasPrefix("./") && Place.isContent(String(text.dropFirst(2))) ? text.dropFirst(2) : text[...]
        let names = path.split(separator: "/", omittingEmptySubsequences: false)
        guard !names.contains(where: ["", ".", ".."].contains) else { return nil }
        
        form = .path(names.map { name in
            name == "**" ? .names : .name(name.map { $0 == "*" ? .run : .character($0) })
        })
    }
    
    // MARK: - Public
    /// Whether it matches `place` where it is written in a configuration in `folder`.
    func matches(_ place: Place, from folder: Path) -> Bool {
        switch (form, place) {
        case let (.path(parts), .path(path)):
            path.isUnder(folder) && matches(path.names.dropFirst(folder.names.count), parts[...])
        
        case (.content, .content):
            place.text == text
        
        case (.path, .content), (.content, .path):
            false
        }
    }
    
    /// How it is written from the root of the repository, where it stands in a configuration in `folder`.
    func text(from folder: Path) -> String {
        isContent ? text : folder.appending(text).text
    }
    
    // MARK: - Private
    private func matches(_ names: ArraySlice<Substring>, _ parts: ArraySlice<Part>) -> Bool {
        guard let part = parts.first else { return names.isEmpty }
        
        switch part {
        case .names:
            return (names.startIndex ... names.endIndex).contains { matches(names[$0...], parts.dropFirst()) }
        
        case let .name(pieces):
            guard let name = names.first else { return false }
            
            return matches(name, pieces[...]) && matches(names.dropFirst(), parts.dropFirst())
        }
    }
    
    private func matches(_ name: Substring, _ pieces: ArraySlice<Piece>) -> Bool {
        guard let piece = pieces.first else { return name.isEmpty }
        
        switch piece {
        case .run:
            return matches(name, pieces.dropFirst()) || (!name.isEmpty && matches(name.dropFirst(), pieces))
        
        case let .character(character):
            return name.first == character && matches(name.dropFirst(), pieces.dropFirst())
        }
    }
}
