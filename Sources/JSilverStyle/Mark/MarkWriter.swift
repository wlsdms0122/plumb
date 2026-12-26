//
//  MarkWriter.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

/// Writes the marks a type lacks, where the members it has leave one place for each.
struct MarkWriter {
    /// A mark or a member of the type, by its lines.
    private struct Part {
        let first: Int
        let last: Int
        let isMark: Bool
        /// The places in the order that it can be at.
        let places: Set<Int>
    }
    
    // MARK: - Property
    private let order = MarkName.allCases
    
    // MARK: - Initializer
    // MARK: - Public
    /// The fix that adds `missing` to `type`, or none where a mark could stand at two places or at none.
    func fix(adding missing: [MarkName], to type: SwiftType) -> Fix? {
        let file = type.file
        let opening = file.line(of: type.memberBlock.leftBrace)
        let closing = file.line(of: type.memberBlock.rightBrace)
        guard opening < closing else { return emptyBodyFix(adding: missing, to: type) }
        guard
            isBlank(file.text(ofLine: closing).prefix { $0 != "}" }),
            let parts = parts(of: type, below: opening),
            let places = places(of: parts, adding: missing)
        else { return nil }
        
        var above: [Int: [MarkName]] = [:]
        for name in missing {
            guard let place = order.firstIndex(of: name) else { return nil }
            
            let next = parts.indices.first { places[$0] > place || places[$0] == place && !parts[$0].isMark }
            above[next ?? parts.count, default: []].append(name)
        }
        
        return Fix(above.sorted { $0.key < $1.key }.map { index, names in
            let previous = index > 0 ? parts[index - 1].last : opening
            let line = index < parts.count
                ? parts[index].first
                : lineAfterContent(from: previous, to: closing, in: file)
            let isAfterContent = line - 1 > previous || index > 0 && !parts[index - 1].isMark
            let isParted = isBlank(file.text(ofLine: line - 1)) || !isAfterContent
            let indentation = self.indentation(of: type, parts: parts)
            let offset = file.offset(ofLine: line)
            
            return TextEdit(
                path: file.path,
                range: offset ..< offset,
                replacement: (isParted ? "" : indentation + file.lineEnding)
                    + text(of: names, indentation: indentation, in: file)
            )
        })
    }
    
    // MARK: - Private
    /// A type written as `struct Page {}` is opened up. One with something between its braces is left as it is.
    private func emptyBodyFix(adding missing: [MarkName], to type: SwiftType) -> Fix? {
        let file = type.file
        let left = file.range(of: type.memberBlock.leftBrace)
        let right = file.range(of: type.memberBlock.rightBrace)
        let start = file.text.utf8.index(file.text.startIndex, offsetBy: left.upperBound)
        let end = file.text.utf8.index(file.text.startIndex, offsetBy: right.lowerBound)
        guard isBlank(file.text[start ..< end]) else { return nil }
        
        let margin = margin(of: type)
        
        return Fix([
            TextEdit(
                path: file.path,
                range: left.upperBound ..< right.lowerBound,
                replacement: file.lineEnding + text(of: missing, indentation: margin + "    ", in: file) + margin
            )
        ])
    }
    
    /// The marks and the members of `type` in order, or none where one of them has no line of its own or could be under
    /// any mark, where there is an `#if` or where a comment is apart from the member below it.
    private func parts(of type: SwiftType, below opening: Int) -> [Part]? {
        let lines = type.marks.map { (line: $0.line, mark: Optional($0), member: SwiftMember?.none) }
            + type.ownMembers.map { (line: $0.line, mark: nil, member: Optional($0)) }
        guard !type.memberBlock.members.contains(where: { $0.decl.is(IfConfigDeclSyntax.self) }) else { return nil }
        
        var parts: [Part] = []
        for (line, mark, member) in lines.sorted(by: { $0.line < $1.line }) {
            let end = parts.last?.last ?? opening
            guard
                line > end,
                let places = mark.map(places) ?? member.flatMap({ places(of: $0, in: type, after: parts) })
            else { return nil }
            
            var first = line
            while mark == nil, first - 1 > end, !isBlank(type.file.text(ofLine: first - 1)) {
                first -= 1
            }
            guard mark != nil || (end + 1 ..< first).allSatisfy({ isBlank(type.file.text(ofLine: $0)) }) else {
                return nil
            }
            
            parts.append(Part(first: first, last: member?.lastLine ?? line, isMark: mark != nil, places: places))
        }
        
        return parts
    }
    
    private func places(of mark: Mark) -> Set<Int>? {
        MarkName(rawValue: mark.name).flatMap(order.firstIndex).map { [$0] }
    }
    
    /// What no mark is for stands above the first one. Anywhere else it could belong to the part on either side.
    private func places(of member: SwiftMember, in type: SwiftType, after parts: [Part]) -> Set<Int>? {
        guard !isToldElsewhere(member, in: type) else { return nil }
        
        if let marks = MarkMembership().marks(for: member) {
            if let mark = member.mark, let name = MarkName(rawValue: mark.name), marks.contains(name) {
                return places(of: mark)
            }
            
            // Only what a type inherits or conforms to calls it in its lifecycle.
            let isAlone = type.declaration.asProtocol(DeclGroupSyntax.self)?.inheritanceClause == nil
            let usual = MarkMembership().usualMarks(for: member) ?? marks
            
            return Set(usual.filter { !isAlone || $0 != .lifecycle }.compactMap { order.firstIndex(of: $0) })
        }
        guard member.kind != .deinitializer else { return [order.count - 1] }
        
        return parts.allSatisfy { $0.places == [-1] } ? [-1] : nil
    }
    
    /// Whether `member` is a test only where the class above that of `type`, which another file may declare, is one of
    /// XCTest.
    private func isToldElsewhere(_ member: SwiftMember, in type: SwiftType) -> Bool {
        guard
            type.kind == .class, !type.inheritedTypes.isEmpty, !type.inheritedTypes.contains("XCTestCase"),
            let function = member.declaration.as(FunctionDeclSyntax.self)
        else { return false }
        
        return function.name.text.hasPrefix("test") && function.attributes.attribute(named: "Test") == nil
    }
    
    /// The one place of each part that keeps all of them in order, or none where there is another way or no way.
    private func places(of parts: [Part], adding missing: [MarkName]) -> [Int]? {
        var lowest: [Int] = []
        for part in parts {
            let floor = lowest.last ?? -1
            guard let place = part.places.filter({ part.isMark ? $0 > floor : $0 >= floor }).min() else { return nil }
            
            lowest.append(place)
        }
        
        var highest: [Int] = []
        var ceiling = order.count - 1
        for part in parts.reversed() {
            guard let place = part.places.filter({ $0 <= ceiling }).max() else { return nil }
            
            highest.append(place)
            ceiling = part.isMark ? place - 1 : place
        }
        
        let held = parts.filter(\.isMark).flatMap(\.places)
        let written = Set(held + missing.compactMap { order.firstIndex(of: $0) } + [-1])
        
        return lowest == highest.reversed() && written.isSuperset(of: lowest) ? lowest : nil
    }
    
    /// The line below the last one before `closing` that is not blank.
    private func lineAfterContent(from previous: Int, to closing: Int, in file: SwiftFile) -> Int {
        var line = closing
        while line - 1 > previous, isBlank(file.text(ofLine: line - 1)) {
            line -= 1
        }
        
        return line
    }
    
    private func indentation(of type: SwiftType, parts: [Part]) -> String {
        guard let first = parts.first else { return margin(of: type) + "    " }
        
        return String(type.file.text(ofLine: first.first).prefix(while: \.isWhitespace))
    }
    
    private func margin(of type: SwiftType) -> String {
        String(type.file.text(ofLine: type.file.line(of: type.declaration)).prefix(while: \.isWhitespace))
    }
    
    private func text(of names: [MarkName], indentation: String, in file: SwiftFile) -> String {
        names.map { "\(indentation)// MARK: - \($0.rawValue)\(file.lineEnding)" }.joined()
    }
    
    private func isBlank(_ text: some StringProtocol) -> Bool {
        text.allSatisfy(\.isWhitespace)
    }
}
