//
//  LineRecognizer.swift
//  LintMarkdown
//
//  Created by JSilver on 12/24/26.
//

/// Tells what a line of Markdown opens, from its text without the space around it.
struct LineRecognizer {
    // MARK: - Property
    /// The elements that open HTML even in the middle of a paragraph.
    private let blockElements: Set<String> = [
        "address", "article", "aside", "blockquote", "body", "center", "details", "dialog", "dd", "div", "dl", "dt",
        "fieldset", "figcaption", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "head", "header",
        "hr", "html", "iframe", "li", "link", "main", "menu", "nav", "ol", "p", "section", "summary", "table",
        "tbody", "td", "tfoot", "th", "thead", "title", "tr", "ul"
    ]
    /// The elements whose text is taken as it is, up to their end.
    private let rawElements: Set<String> = ["pre", "script", "style", "textarea"]
    
    // MARK: - Initializer
    // MARK: - Public
    func isHeading(_ text: String) -> Bool {
        let level = text.prefix { $0 == "#" }.count
        
        return (1 ... 6).contains(level) && text.dropFirst(level).first.map { $0 == " " || $0 == "\t" } ?? true
    }
    
    /// Whether it makes a heading of the paragraph above it.
    func isUnderline(_ text: String) -> Bool {
        text.allSatisfy { $0 == "=" } || text.allSatisfy { $0 == "-" }
    }
    
    func isThematicBreak(_ text: String) -> Bool {
        let marks = text.filter { !$0.isWhitespace }
        guard marks.count >= 3, let first = marks.first, "-_*".contains(first) else { return false }
        
        return marks.allSatisfy { $0 == first }
    }
    
    /// The fence that `text` opens a block of code with: three or more of one mark.
    func fence(_ text: String) -> String? {
        guard let first = text.first, "`~".contains(first) else { return nil }
        
        let fence = text.prefix { $0 == first }
        guard fence.count >= 3, first == "~" || !text.dropFirst(fence.count).contains("`") else { return nil }
        
        return String(fence)
    }
    
    func isClosing(_ text: String, of fence: String) -> Bool {
        text.count >= fence.count && text.allSatisfy { $0 == fence.first }
    }
    
    /// Whether `text` opens a formula that it does not close.
    func isFormula(_ text: String) -> Bool {
        text.hasPrefix("$$") && !text.dropFirst(2).contains("$$")
    }
    
    /// The length of the marker of a list item that `text` starts with.
    ///
    /// - Parameter interrupts: Whether a paragraph is open, which only an item with a text goes between, and of the
    ///   numbered ones only the first.
    func itemMarker(_ text: String, interrupts: Bool) -> Int? {
        let number = text.prefix { $0.isASCII && $0.isNumber }
        let marker = text.dropFirst(number.count).first
        let isMarker = number.isEmpty ? marker.map("-+*".contains) : marker.map(".)".contains)
        guard isMarker == true, number.count <= 9 else { return nil }
        
        let rest = text.dropFirst(number.count + 1)
        guard rest.first.map({ $0 == " " || $0 == "\t" }) ?? true else { return nil }
        guard !interrupts || (!rest.isEmpty && (number.isEmpty || number == "1")) else { return nil }
        
        return number.count + 1
    }
    
    /// What ends the HTML that `text` opens, or none where it opens none.
    func html(_ text: String, interrupts: Bool) -> HTMLEnd? {
        guard text.hasPrefix("<") else { return nil }
        
        if text.hasPrefix("<!--") {
            return .text("-->")
        }
        if text.hasPrefix("<?") {
            return .text("?>")
        }
        if text.hasPrefix("<!") {
            return .text(">")
        }
        
        let isClosing = text.hasPrefix("</")
        let name = text.dropFirst(isClosing ? 2 : 1).prefix { $0.isASCII && ($0.isLetter || $0.isNumber) }.lowercased()
        let next = text.dropFirst((isClosing ? 2 : 1) + name.count).first
        guard !name.isEmpty, next.map({ $0.isWhitespace || $0 == ">" || $0 == "/" }) ?? true else { return nil }
        
        if !isClosing, rawElements.contains(name) {
            return .text("</\(name)>")
        }
        if blockElements.contains(name) {
            return .blankLine
        }
        
        let isAlone = text.hasSuffix(">") && !text.dropLast().contains(">")
        
        return isAlone && !interrupts ? .blankLine : nil
    }
    
    /// Whether `text` is the row under the head of a table, with as many cells as `head`.
    func isDelimiterRow(_ text: String, under head: String) -> Bool {
        let cells = cells(of: text)
        guard text.contains("|"), cells.count == self.cells(of: head).count else { return false }
        
        return cells.allSatisfy { cell in
            let dashes = cell.drop { $0 == ":" }.prefix { $0 == "-" }
            
            return !dashes.isEmpty && cell.filter { $0 != "-" }.allSatisfy { $0 == ":" }
        }
    }
    
    /// Whether `text` gives a link its address. A note at the foot, `[^1]:`, is prose.
    func isDefinition(_ text: String) -> Bool {
        guard text.hasPrefix("["), !text.hasPrefix("[^"), let close = text.firstRange(of: "]:") else { return false }
        
        return !text[..<close.lowerBound].contains("]")
    }
    
    func isFootnote(_ text: String) -> Bool {
        guard text.hasPrefix("[^"), let close = text.firstRange(of: "]:") else { return false }
        
        return !text[..<close.lowerBound].contains("]")
    }
    
    /// Whether `text` opens or closes a container, as many tools for sites have it: `::: tip`.
    func isContainerMark(_ text: String) -> Bool {
        text.hasPrefix(":::")
    }
    
    /// Whether `text` names the kind of a quote: `[!NOTE]`.
    func isAlert(_ text: String) -> Bool {
        text.hasPrefix("[!") && text.hasSuffix("]") && text.dropFirst(2).dropLast().allSatisfy(\.isLetter)
    }
    
    // MARK: - Private
    private func cells(of row: String) -> [String] {
        var cells = [""]
        var isEscaped = false
        for character in row {
            if character == "|", !isEscaped {
                cells.append("")
            } else {
                cells[cells.count - 1].append(character)
            }
            isEscaped = character == "\\" && !isEscaped
        }
        if row.hasPrefix("|") {
            cells.removeFirst()
        }
        if row.hasSuffix("|"), cells.count > 1 {
            cells.removeLast()
        }
        
        return cells.map { cell in
            let start = cell.drop(while: \.isWhitespace)
            
            return start.lastIndex { !$0.isWhitespace }.map { String(start[...$0]) } ?? ""
        }
    }
}
