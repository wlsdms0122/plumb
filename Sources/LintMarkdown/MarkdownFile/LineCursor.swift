//
//  LineCursor.swift
//  LintMarkdown
//
//  Created by JSilver on 12/24/26.
//

/// A place on one line, moved past the markers of the quotes and lists the line is in. Space is counted in columns, and
/// a tab reaches to the next column that is a multiple of four.
struct LineCursor {
    // MARK: - Property
    /// The bytes of the file.
    private let bytes: [UInt8]
    /// Where the line ends, its line feed aside.
    private let end: Int
    private var offset: Int
    private var column = 0
    /// The columns of a tab that are still ahead, where only a part of it is passed.
    private var owed = 0
    
    /// Where the text after the space ahead starts.
    private var contentStart: Int {
        bytes[offset ..< end].firstIndex { !Self.isSpace($0) } ?? end
    }
    
    var isBlank: Bool {
        contentStart == end
    }
    
    /// The columns of space ahead.
    var indentation: Int {
        var reached = column
        for byte in bytes[offset ..< contentStart] {
            reached += width(of: byte, at: reached)
        }
        
        return owed + reached - column
    }
    
    /// The text after the space ahead, without the space at its end.
    var content: String {
        String(decoding: bytes[contentRange], as: UTF8.self)
    }
    
    var contentRange: Range<Int> {
        let start = contentStart
        let last = bytes[start ..< end].lastIndex { !Self.isSpace($0) }
        
        return start ..< (last.map { $0 + 1 } ?? start)
    }
    
    /// Whether the line ends in two spaces or more.
    var endsInSpaces: Bool {
        bytes[contentRange.upperBound ..< end].filter { $0 == UInt8(ascii: " ") }.count >= 2
    }
    
    // MARK: - Initializer
    init(bytes: [UInt8], range: Range<Int>) {
        self.bytes = bytes
        self.offset = range.lowerBound
        self.end = range.upperBound
    }
    
    // MARK: - Public
    /// Moves past `columns` of the space ahead, or past all of it where there is less.
    mutating func skip(columns: Int) {
        let paid = min(owed, columns)
        owed -= paid
        var left = columns - paid
        while left > 0, offset < end, Self.isSpace(bytes[offset]) {
            let width = width(of: bytes[offset], at: column)
            offset += 1
            column += width
            owed = max(width - left, 0)
            left -= min(width, left)
        }
    }
    
    /// Moves past the space ahead and the `count` bytes of a marker after it.
    mutating func skip(marker count: Int) {
        skip(columns: indentation)
        offset += count
        column += count
    }
    
    // MARK: - Private
    private static func isSpace(_ byte: UInt8) -> Bool {
        [UInt8(ascii: " "), UInt8(ascii: "\t"), UInt8(ascii: "\r")].contains(byte)
    }
    
    private func width(of byte: UInt8, at column: Int) -> Int {
        byte == UInt8(ascii: "\t") ? 4 - column % 4 : 1
    }
}
