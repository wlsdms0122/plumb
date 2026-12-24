//
//  ScalarOffsetTable.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

/// Where the Unicode scalar values of a text begin in its bytes. The exchange counts in the first and a `TextEdit` in
/// the second.
struct ScalarOffsetTable {
    // MARK: - Property
    /// The offset in bytes of each, and of the end.
    private let starts: [Int]
    
    // MARK: - Initializer
    init(_ text: String) {
        var starts = [0]
        for scalar in text.unicodeScalars {
            starts.append(starts[starts.count - 1] + UTF8.width(scalar))
        }
        
        self.starts = starts
    }
    
    // MARK: - Public
    /// How many bytes are before the one with `count` before it, or none where the text has fewer.
    func bytes(before count: Int) -> Int? {
        starts.indices.contains(count) ? starts[count] : nil
    }
    
    /// How many are before the one that begins after `bytes`, or none where none does.
    func scalars(before bytes: Int) -> Int? {
        var range = starts.indices
        while let middle = range.isEmpty ? nil : range.lowerBound + range.count / 2 {
            if starts[middle] == bytes {
                return middle
            }
            
            range = starts[middle] < bytes ? middle + 1 ..< range.upperBound : range.lowerBound ..< middle
        }
        
        return nil
    }
    
    // MARK: - Private
}
