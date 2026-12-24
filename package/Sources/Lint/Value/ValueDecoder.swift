//
//  ValueDecoder.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Makes a Swift value from one of a document. No type is taken for another, and a key nothing asks for is an error.
struct ValueDecoder: Decoder {
    /// The keys met and the keys read, by their paths, and the properties asked of the table at each path.
    private final class Record {
        var met: Set<String> = []
        var read: Set<String> = []
        var properties: [String: [String]] = [:]
    }
    
    private struct KeyedContainer<Key: CodingKey>: KeyedDecodingContainerProtocol {
        let decoder: ValueDecoder
        let entries: [String: Value]
        
        var codingPath: [any CodingKey] { decoder.codingPath }
        var allKeys: [Key] { entries.keys.sorted().compactMap { Key(stringValue: $0) } }
        
        func contains(_ key: Key) -> Bool {
            entries[decoder.key(asked: key).stringValue] != nil
        }
        
        func decodeNil(forKey key: Key) throws -> Bool {
            false
        }
        
        func decode<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T {
            try child(forKey: key, isStringKeyed: type is any StringKeyed.Type).make(type)
        }
        
        func nestedContainer<Nested: CodingKey>(
            keyedBy type: Nested.Type,
            forKey key: Key
        ) throws -> KeyedDecodingContainer<Nested> {
            try child(forKey: key).container(keyedBy: type)
        }
        
        func nestedUnkeyedContainer(forKey key: Key) throws -> any UnkeyedDecodingContainer {
            try child(forKey: key).unkeyedContainer()
        }
        
        func superDecoder() throws -> any Decoder {
            decoder
        }
        
        func superDecoder(forKey key: Key) throws -> any Decoder {
            try child(forKey: key)
        }
        
        private func child(forKey key: Key, isStringKeyed: Bool = false) throws -> ValueDecoder {
            let key = decoder.key(asked: key)
            let path = codingPath + [key]
            decoder.record.read.insert(ValueKey.path(path))
            guard let value = entries[key.stringValue] else { throw ValueError.keyNotFound(ValueKey.path(path)) }
            
            return ValueDecoder(value, path: path, isStringKeyed: isStringKeyed, of: decoder)
        }
    }
    
    private struct UnkeyedContainer: UnkeyedDecodingContainer {
        let decoder: ValueDecoder
        let elements: [Value]
        var currentIndex = 0
        
        var codingPath: [any CodingKey] { decoder.codingPath }
        var count: Int? { elements.count }
        var isAtEnd: Bool { currentIndex == elements.count }
        
        mutating func decodeNil() throws -> Bool {
            false
        }
        
        mutating func decode<T: Decodable>(_ type: T.Type) throws -> T {
            try next(isStringKeyed: type is any StringKeyed.Type).make(type)
        }
        
        mutating func nestedContainer<Nested: CodingKey>(
            keyedBy type: Nested.Type
        ) throws -> KeyedDecodingContainer<Nested> {
            try next().container(keyedBy: type)
        }
        
        mutating func nestedUnkeyedContainer() throws -> any UnkeyedDecodingContainer {
            try next().unkeyedContainer()
        }
        
        mutating func superDecoder() throws -> any Decoder {
            try next()
        }
        
        private mutating func next(isStringKeyed: Bool = false) throws -> ValueDecoder {
            let path = codingPath + [ValueKey(intValue: currentIndex)]
            guard !isAtEnd else { throw ValueError.keyNotFound(ValueKey.path(path)) }
            
            defer { currentIndex += 1 }
            
            return ValueDecoder(elements[currentIndex], path: path, isStringKeyed: isStringKeyed, of: decoder)
        }
    }
    
    private struct SingleValueContainer: SingleValueDecodingContainer {
        let decoder: ValueDecoder
        
        var codingPath: [any CodingKey] { decoder.codingPath }
        
        func decodeNil() -> Bool {
            false
        }
        
        func decode<T: Decodable>(_ type: T.Type) throws -> T {
            try decoder.make(type)
        }
    }
    
    // MARK: - Property
    let codingPath: [any CodingKey]
    let userInfo: [CodingUserInfoKey: Any]
    private let value: Value
    private let isStringKeyed: Bool
    private let record: Record
    
    /// The properties asked for so far, by the path of the table they were asked of. Those of a table whose keys are
    /// data are not among them.
    var properties: [String: [String]] { record.properties }
    
    // MARK: - Initializer
    /// - Parameter path: The keys `value` stands under in its document.
    /// - Parameter folder: The one the paths in the document are written from.
    init(_ value: Value, at path: [ValueKey], in folder: Path) {
        self.init(value, path: path, isStringKeyed: false, userInfo: [.folder: folder], record: Record())
    }
    
    private init(_ value: Value, path: [any CodingKey], isStringKeyed: Bool, of parent: ValueDecoder) {
        self.init(value, path: path, isStringKeyed: isStringKeyed, userInfo: parent.userInfo, record: parent.record)
    }
    
    private init(
        _ value: Value,
        path: [any CodingKey],
        isStringKeyed: Bool,
        userInfo: [CodingUserInfoKey: Any],
        record: Record
    ) {
        self.codingPath = path
        self.userInfo = userInfo
        self.value = value
        self.isStringKeyed = isStringKeyed
        self.record = record
        
        if case let .table(entries) = value {
            record.met.formUnion(entries.keys.map { ValueKey.path(path + [ValueKey(stringValue: $0)]) })
        }
    }
    
    // MARK: - Public
    func decode<T: Decodable>(_ type: T.Type) throws(ValueError) -> T {
        do {
            let made = try make(type)
            if let key = record.met.subtracting(record.read).min() {
                throw ValueError.unknownKey(key)
            }
            
            return made
        } catch {
            throw ValueError(error, at: ValueKey.path(codingPath))
        }
    }
    
    func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> {
        guard case let .table(entries) = value else { throw mismatch("a table") }
        
        return KeyedDecodingContainer(KeyedContainer(decoder: self, entries: entries))
    }
    
    func unkeyedContainer() throws -> any UnkeyedDecodingContainer {
        guard case let .array(elements) = value else { throw mismatch("an array") }
        
        return UnkeyedContainer(decoder: self, elements: elements)
    }
    
    func singleValueContainer() throws -> any SingleValueDecodingContainer {
        SingleValueContainer(decoder: self)
    }
    
    // MARK: - Private
    /// The key `property` is written under.
    private func key(asked property: any CodingKey) -> ValueKey {
        let name = property.stringValue
        guard !isStringKeyed else { return ValueKey(stringValue: name) }
        
        let path = ValueKey.path(codingPath)
        if record.properties[path]?.contains(name) != true {
            record.properties[path, default: []].append(name)
        }
        
        return ValueKey(property: name) ?? ValueKey(stringValue: name)
    }
    
    private func make<T: Decodable>(_ type: T.Type) throws -> T {
        switch type {
        case is String.Type:
            guard case let .string(string) = value, let made = string as? T else { throw mismatch("a string") }
            
            return made
            
        case is Bool.Type:
            guard case let .boolean(boolean) = value, let made = boolean as? T else { throw mismatch("a boolean") }
            
            return made
            
        case is Double.Type:
            guard case let .float(float) = value, let made = float as? T else { throw mismatch("a float") }
            
            return made
            
        case is Float.Type:
            guard case let .float(float) = value, let made = Float(float) as? T else { throw mismatch("a float") }
            
            return made
            
        case let type as any FixedWidthInteger.Type:
            guard case let .integer(integer) = value else { throw mismatch("an integer") }
            guard let made = type.init(exactly: integer) as? T else {
                throw ValueError.invalidValue(key: ValueKey.path(codingPath), reason: "\(integer) is out of its range")
            }
            
            return made
            
        default:
            return try T(from: self)
        }
    }
    
    private func mismatch(_ expected: String) -> ValueError {
        .invalidValue(key: ValueKey.path(codingPath), reason: "it is \(expected) and not \(value.type)")
    }
}
