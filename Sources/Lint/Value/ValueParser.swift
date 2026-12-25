//
//  ValueParser.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import TOMLKit

/// Reads the text of a TOML document.
struct ValueParser {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    /// The table the document is.
    func parse(_ text: String) throws(ValueSyntaxError) -> Value {
        // TOMLKit hands the text and its strings over as C strings, so what follows a NUL would be gone unsaid.
        if let line = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .firstIndex(where: holdsNull) {
            throw ValueSyntaxError(line: line + 1, reason: "a NUL character cannot be read")
        }
        
        do {
            return value(try TOMLTable(string: text))
        } catch let error as TOMLParseError {
            throw ValueSyntaxError(line: error.source.begin.line, reason: error.description)
        } catch {
            throw ValueSyntaxError(line: nil, reason: String(describing: error))
        }
    }
    
    // MARK: - Private
    private func holdsNull(_ line: Substring) -> Bool {
        ["\0", "\\u0000", "\\U00000000"].contains(where: line.contains)
    }
    
    private func value(_ table: TOMLTable) -> Value {
        .table(Dictionary(uniqueKeysWithValues: zip(table.keys, table.values.map(value))))
    }
    
    private func value(_ value: any TOMLValueConvertible) -> Value {
        if let string = value.string {
            return .string(string)
        }
        if let integer = value.int {
            return .integer(integer)
        }
        if let float = value.double {
            return .float(float)
        }
        if let boolean = value.bool {
            return .boolean(boolean)
        }
        if let array = value.array {
            return .array(array.map { self.value($0) })
        }
        if let table = value.table {
            return self.value(table)
        }
        
        return .moment(value.type.description)
    }
}
