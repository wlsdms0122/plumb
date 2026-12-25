//
//  FixObject.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// The fix of a finding, as the exchange has it. What stands before a run is counted in Unicode scalar values.
struct FixObject: Codable {
    struct EditObject: Codable {
        let start: WholeNumber
        let end: WholeNumber
        let text: String
    }
    
    // MARK: - Property
    let path: Path
    let edits: [EditObject]
    
    // MARK: - Initializer
    /// None where `fix` has no edit, or one that is not in the text of `offsets`.
    init?(_ fix: Fix, in offsets: ScalarOffsetTable) {
        guard let path = fix.edits.first?.path else { return nil }
        
        self.path = path
        self.edits = fix.edits.compactMap { edit in
            guard
                let start = offsets.scalars(before: edit.range.lowerBound),
                let end = offsets.scalars(before: edit.range.upperBound)
            else { return nil }
            
            return EditObject(start: WholeNumber(start), end: WholeNumber(end), text: edit.replacement)
        }
        guard edits.count == fix.edits.count else { return nil }
    }
    
    // MARK: - Public
    /// The same as edits of bytes, or none where one is not in the text of `offsets`.
    func fix(in offsets: ScalarOffsetTable) -> Fix? {
        let edits = edits.compactMap { edit -> TextEdit? in
            guard
                let start = offsets.bytes(before: edit.start.value),
                let end = offsets.bytes(before: edit.end.value),
                start <= end
            else { return nil }
            
            return TextEdit(path: path, range: start ..< end, replacement: edit.text)
        }
        
        return edits.count == self.edits.count ? Fix(edits) : nil
    }
    
    // MARK: - Private
}
