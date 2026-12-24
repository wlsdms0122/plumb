//
//  ValueTable.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A table of a document whose keys are known beforehand.
struct ValueTable {
    // MARK: - Property
    private let entries: [String: Value]
    private let path: String
    
    // MARK: - Initializer
    /// - Parameter path: The key the table stands under, or an empty one for the document.
    init(_ value: Value, at path: String, keys: Set<String>) throws(ValueError) {
        guard case let .table(entries) = value else {
            throw .invalidValue(key: path, reason: "it is a table and not \(value.type)")
        }
        
        self.entries = entries
        self.path = path
        if let unknown = entries.keys.filter({ !keys.contains($0) }).min() {
            throw .unknownKey(self.path(of: unknown))
        }
    }
    
    // MARK: - Public
    func path(of key: String) -> String {
        path.isEmpty ? key : "\(path).\(key)"
    }
    
    /// The value under `key`, or none where the table does not have it.
    subscript(key: String) -> Value? {
        entries[key]
    }
    
    func string(_ key: String) throws(ValueError) -> String {
        guard let value = entries[key] else { throw .keyNotFound(path(of: key)) }
        
        return try string(value, at: path(of: key))
    }
    
    func boolean(_ key: String) throws(ValueError) -> Bool {
        guard let value = entries[key] else { throw .keyNotFound(path(of: key)) }
        guard case let .boolean(boolean) = value else {
            throw .invalidValue(key: path(of: key), reason: "it is a boolean and not \(value.type)")
        }
        
        return boolean
    }
    
    /// The string under `key`, which has something in it other than white space.
    func reason(_ key: String) throws(ValueError) -> String {
        let reason = try string(key)
        guard reason.contains(where: { !$0.isWhiteSpace }) else {
            throw .invalidValue(key: path(of: key), reason: "it says why, and is empty")
        }
        
        return reason
    }
    
    /// The string under `key`, which is one line with something in it other than white space.
    func line(_ key: String) throws(ValueError) -> String {
        let line = try string(key)
        guard line.contains(where: { !$0.isWhiteSpace }) else {
            throw .invalidValue(key: path(of: key), reason: "there is nothing in it")
        }
        
        return try self.line(line, at: path(of: key))
    }
    
    /// The strings in the array under `key`, which the table has, each one line and with its own path.
    func lines(_ key: String) throws(ValueError) -> [(path: String, text: String)] {
        guard entries[key] != nil else { throw .keyNotFound(path(of: key)) }
        
        var lines: [(path: String, text: String)] = []
        for (path, text) in try strings(key) {
            lines.append((path, try line(text, at: path)))
        }
        
        return lines
    }
    
    /// The strings in the array under `key`, each with its own path. None where the table does not have it.
    func strings(_ key: String) throws(ValueError) -> [(path: String, text: String)] {
        var strings: [(path: String, text: String)] = []
        for (path, value) in try elements(key) {
            strings.append((path, try string(value, at: path)))
        }
        
        return strings
    }
    
    /// What the array under `key` holds, each with its own path. Nothing where the table does not have it.
    func elements(_ key: String) throws(ValueError) -> [(path: String, value: Value)] {
        guard let value = entries[key] else { return [] }
        guard case let .array(elements) = value else {
            throw .invalidValue(key: path(of: key), reason: "it is an array and not \(value.type)")
        }
        
        return elements.enumerated().map { ("\(path(of: key))[\($0.offset)]", $0.element) }
    }
    
    // MARK: - Private
    private func line(_ text: String, at path: String) throws(ValueError) -> String {
        guard !text.utf8.contains(UInt8(ascii: "\n")) else {
            throw .invalidValue(key: path, reason: "it is more than one line")
        }
        
        return text
    }
    
    private func string(_ value: Value, at path: String) throws(ValueError) -> String {
        guard case let .string(text) = value else {
            throw .invalidValue(key: path, reason: "it is a string and not \(value.type)")
        }
        
        return text
    }
}
