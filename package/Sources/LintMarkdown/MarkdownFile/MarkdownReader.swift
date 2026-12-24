//
//  MarkdownReader.swift
//  LintMarkdown
//
//  Created by JSilver on 12/24/26.
//

/// Reads a text line by line into blocks, as far as telling prose from what is not prose takes.
struct MarkdownReader {
    /// What holds blocks.
    private enum Container {
        case quote
        /// An item of a list, whose text stands `indentation` columns in.
        case item(indentation: Int)
    }
    
    /// How the open block takes the lines after it.
    private enum Mode {
        /// As long as they start nothing else.
        case prose
        case row
        case indented
        case fenced(String)
        case formula
        case html(HTMLEnd)
    }
    
    // MARK: - Property
    private let bytes: [UInt8]
    private let recognizer = LineRecognizer()
    private var blocks: [MarkdownBlock] = []
    private var containers: [Container] = []
    private var open: (kind: MarkdownBlock.Kind, mode: Mode, lines: [MarkdownLine])?
    
    // MARK: - Initializer
    init(text: String) {
        self.bytes = Array(text.utf8)
    }
    
    // MARK: - Public
    mutating func read() -> [MarkdownBlock] {
        let lines = lineRanges().enumerated().map { index, range in
            (number: index + 1, cursor: LineCursor(bytes: bytes, range: range))
        }
        let matter = frontMatter(of: lines)
        if !matter.isEmpty {
            blocks.append(MarkdownBlock(kind: .frontMatter, lines: matter))
        }
        for (number, cursor) in lines.dropFirst(matter.count) {
            read(cursor, number: number)
        }
        close()
        
        return blocks
    }
    
    // MARK: - Private
    private func lineRanges() -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        var start = 0
        for (offset, byte) in bytes.enumerated() where byte == UInt8(ascii: "\n") {
            ranges.append(start ..< offset)
            start = offset + 1
        }
        
        return ranges + [start ..< bytes.count]
    }
    
    private func frontMatter(of lines: [(number: Int, cursor: LineCursor)]) -> [MarkdownLine] {
        guard
            let endings = ["---": ["---", "..."], "+++": ["+++"]][lines.first?.cursor.content ?? ""],
            let end = lines.dropFirst().firstIndex(where: { endings.contains($0.cursor.content) })
        else { return [] }
        
        return lines[...end].map { line($0.cursor, number: $0.number) }
    }
    
    private mutating func read(_ start: LineCursor, number: Int) {
        var cursor = start
        let matched = passContainers(&cursor)
        let isInside = matched == containers.count
        if takesAsIs(cursor, number: number, isInside: isInside) {
            return
        }
        guard !cursor.isBlank else {
            close()
            containers.removeLast(containers.count - matched)
            return
        }
        
        let isAfterProse = open?.kind == .paragraph
        var isNested = false
        while let container = openContainer(&cursor, interrupts: isAfterProse && isInside && !isNested) {
            if !isNested {
                close()
                containers.removeLast(containers.count - matched)
                isNested = true
            }
            containers.append(container)
        }
        guard !cursor.isBlank else { return }
        
        if !isNested, goesOn(cursor, number: number, isInside: isInside) {
            return
        }
        if !isNested {
            close()
            containers.removeLast(containers.count - matched)
        }
        begin(cursor, number: number)
    }
    
    /// Moves `cursor` past the markers of the open containers, and tells how many of them the line is in.
    private func passContainers(_ cursor: inout LineCursor) -> Int {
        for (index, container) in containers.enumerated() {
            switch container {
            case .quote:
                guard cursor.indentation < 4, cursor.content.hasPrefix(">") else { return index }
                
                passQuote(&cursor)
                
            case let .item(indentation):
                guard cursor.isBlank || cursor.indentation >= indentation else { return index }
                
                cursor.skip(columns: indentation)
            }
        }
        
        return containers.count
    }
    
    private func passQuote(_ cursor: inout LineCursor) {
        cursor.skip(marker: 1)
        cursor.skip(columns: 1)
    }
    
    /// Gives the line to the open block where that takes lines whatever they say.
    private mutating func takesAsIs(_ cursor: LineCursor, number: Int, isInside: Bool) -> Bool {
        guard isInside, let mode = open?.mode else { return false }
        
        let isLast: Bool
        switch mode {
        case .prose, .row:
            return false
            
        case .indented:
            guard cursor.isBlank || cursor.indentation >= 4 else { return false }
            
            isLast = false
            
        case let .fenced(fence):
            isLast = cursor.indentation < 4 && recognizer.isClosing(cursor.content, of: fence)
            
        case .formula:
            isLast = cursor.content.hasSuffix("$$")
            
        case .html(.blankLine):
            guard !cursor.isBlank else { return false }
            
            isLast = false
            
        case let .html(.text(text)):
            isLast = cursor.content.lowercased().contains(text)
        }
        
        extend(with: line(cursor, number: number))
        if isLast {
            close()
        }
        
        return true
    }
    
    /// The quote or the item that starts at `cursor`, which is moved past its marker.
    private func openContainer(_ cursor: inout LineCursor, interrupts: Bool) -> Container? {
        let indentation = cursor.indentation
        let text = cursor.content
        guard indentation < 4, !cursor.isBlank else { return nil }
        
        if text.hasPrefix(">") {
            passQuote(&cursor)
            return .quote
        }
        guard
            !recognizer.isThematicBreak(text),
            let marker = recognizer.itemMarker(text, interrupts: interrupts)
        else { return nil }
        
        cursor.skip(marker: marker)
        // Five or more columns are one after the marker and code after that.
        let space = cursor.isBlank || cursor.indentation > 4 ? 1 : cursor.indentation
        cursor.skip(columns: space)
        
        return .item(indentation: indentation + marker + space)
    }
    
    /// Gives the line to the open paragraph or table where it starts nothing of its own.
    private mutating func goesOn(_ cursor: LineCursor, number: Int, isInside: Bool) -> Bool {
        guard let open else { return false }
        
        let text = cursor.content
        let isPlain = cursor.indentation >= 4 || !startsBlock(text)
        switch open.mode {
        case .row where isInside && isPlain:
            extend(with: line(cursor, number: number))
            return true
            
        case .prose:
            if isInside, cursor.indentation < 4, recognizer.isUnderline(text) {
                self.open = nil
                blocks.append(MarkdownBlock(kind: .heading, lines: open.lines + [line(cursor, number: number)]))
                return true
            }
            if isInside, let head = open.lines.last, recognizer.isDelimiterRow(text, under: head.text) {
                self.open?.lines.removeLast()
                close()
                self.open = (.table, .row, [head, line(cursor, number: number)])
                return true
            }
            guard isPlain else { return false }
            
            extend(with: line(cursor, number: number))
            return true
            
        default:
            return false
        }
    }
    
    /// Whether `text` starts a block though a paragraph is open.
    private func startsBlock(_ text: String) -> Bool {
        recognizer.isHeading(text)
            || recognizer.isThematicBreak(text)
            || recognizer.fence(text) != nil
            || recognizer.isFormula(text)
            || recognizer.isFootnote(text)
            || recognizer.isContainerMark(text)
            || recognizer.html(text, interrupts: true) != nil
    }
    
    private mutating func begin(_ cursor: LineCursor, number: Int) {
        let text = cursor.content
        let line = line(cursor, number: number)
        if cursor.indentation >= 4 {
            open = (.code, .indented, [line])
        } else if recognizer.isHeading(text) {
            blocks.append(MarkdownBlock(kind: .heading, lines: [line]))
        } else if recognizer.isThematicBreak(text) {
            blocks.append(MarkdownBlock(kind: .thematicBreak, lines: [line]))
        } else if recognizer.isAlert(text) {
            blocks.append(MarkdownBlock(kind: .alert, lines: [line]))
        } else if recognizer.isContainerMark(text) {
            blocks.append(MarkdownBlock(kind: .containerMark, lines: [line]))
        } else if let fence = recognizer.fence(text) {
            open = (.code, .fenced(fence), [line])
        } else if recognizer.isFormula(text) {
            open = (.code, .formula, [line])
        } else if let end = recognizer.html(text, interrupts: false) {
            open = (.html, .html(end), [line])
            if case let .text(closing) = end, text.lowercased().contains(closing) {
                close()
            }
        } else {
            open = (.paragraph, .prose, [line])
        }
    }
    
    private mutating func extend(with line: MarkdownLine) {
        open?.lines.append(line)
    }
    
    private mutating func close() {
        guard let closed = open else { return }
        
        open = nil
        let definitions = closed.kind == .paragraph
            ? Array(closed.lines.prefix { recognizer.isDefinition($0.text) })
            : []
        if !definitions.isEmpty {
            blocks.append(MarkdownBlock(kind: .definition, lines: definitions))
        }
        if closed.lines.count > definitions.count {
            blocks.append(MarkdownBlock(kind: closed.kind, lines: Array(closed.lines.dropFirst(definitions.count))))
        }
    }
    
    private func line(_ cursor: LineCursor, number: Int) -> MarkdownLine {
        let text = cursor.content
        let slashes = text.reversed().prefix { $0 == "\\" }.count
        
        return MarkdownLine(
            number: number,
            text: text,
            range: cursor.contentRange,
            endsInBreak: cursor.endsInSpaces
                || !slashes.isMultiple(of: 2)
                || ["<br>", "<br/>", "<br />"].contains(where: text.lowercased().hasSuffix)
        )
    }
}
