//
//  ValueEncoder.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Writes a Swift value as one of a document, under the keys that `ValueDecoder` reads it from.
struct ValueEncoder: Encoder {
    /// A value that is still written to, and the properties written into the table at each path.
    private final class Storage {
        var value: Value?
        var entries: [String: Storage]?
        var elements: [Storage]?
        
        var written: Value {
            if let entries {
                return .table(entries.mapValues(\.written))
            }
            if let elements {
                return .array(elements.map(\.written))
            }
            
            return value ?? .table([:])
        }
    }
    
    private final class Record {
        var properties: [String: [String]] = [:]
    }
    
    private struct KeyedContainer<Key: CodingKey>: KeyedEncodingContainerProtocol {
        let encoder: ValueEncoder
        
        var codingPath: [any CodingKey] { encoder.codingPath }
        
        mutating func encodeNil(forKey key: Key) throws {
            throw encoder.nothing(at: codingPath + [key])
        }
        
        mutating func encode<T: Encodable>(_ value: T, forKey key: Key) throws {
            try child(forKey: key, isStringKeyed: value is any StringKeyed).write(value)
        }
        
        mutating func nestedContainer<Nested: CodingKey>(
            keyedBy type: Nested.Type,
            forKey key: Key
        ) -> KeyedEncodingContainer<Nested> {
            child(forKey: key).container(keyedBy: type)
        }
        
        mutating func nestedUnkeyedContainer(forKey key: Key) -> any UnkeyedEncodingContainer {
            child(forKey: key).unkeyedContainer()
        }
        
        mutating func superEncoder() -> any Encoder {
            encoder
        }
        
        mutating func superEncoder(forKey key: Key) -> any Encoder {
            child(forKey: key)
        }
        
        private func child(forKey key: Key, isStringKeyed: Bool = false) -> ValueEncoder {
            let key = encoder.key(of: key)
            let storage = Storage()
            encoder.storage.entries?[key.stringValue] = storage
            
            return ValueEncoder(storage, path: codingPath + [key], isStringKeyed: isStringKeyed, of: encoder)
        }
    }
    
    private struct UnkeyedContainer: UnkeyedEncodingContainer {
        let encoder: ValueEncoder
        
        var codingPath: [any CodingKey] { encoder.codingPath }
        var count: Int { encoder.storage.elements?.count ?? 0 }
        
        mutating func encodeNil() throws {
            throw encoder.nothing(at: codingPath)
        }
        
        mutating func encode<T: Encodable>(_ value: T) throws {
            try next(isStringKeyed: value is any StringKeyed).write(value)
        }
        
        mutating func nestedContainer<Nested: CodingKey>(
            keyedBy type: Nested.Type
        ) -> KeyedEncodingContainer<Nested> {
            next().container(keyedBy: type)
        }
        
        mutating func nestedUnkeyedContainer() -> any UnkeyedEncodingContainer {
            next().unkeyedContainer()
        }
        
        mutating func superEncoder() -> any Encoder {
            next()
        }
        
        private func next(isStringKeyed: Bool = false) -> ValueEncoder {
            let storage = Storage()
            let path = codingPath + [ValueKey(intValue: count)]
            encoder.storage.elements?.append(storage)
            
            return ValueEncoder(storage, path: path, isStringKeyed: isStringKeyed, of: encoder)
        }
    }
    
    private struct SingleValueContainer: SingleValueEncodingContainer {
        let encoder: ValueEncoder
        
        var codingPath: [any CodingKey] { encoder.codingPath }
        
        mutating func encodeNil() throws {
            throw encoder.nothing(at: codingPath)
        }
        
        mutating func encode<T: Encodable>(_ value: T) throws {
            try encoder.write(value)
        }
    }
    
    // MARK: - Property
    let codingPath: [any CodingKey]
    let userInfo: [CodingUserInfoKey: Any]
    private let isStringKeyed: Bool
    private let storage: Storage
    private let record: Record
    
    /// The properties written so far, by the path of the table they are in.
    var properties: [String: [String]] { record.properties }
    
    // MARK: - Initializer
    /// - Parameter folder: The one the paths of the document are written from.
    init(in folder: Path) {
        self.codingPath = []
        self.userInfo = [.folder: folder]
        self.isStringKeyed = false
        self.storage = Storage()
        self.record = Record()
    }
    
    private init(_ storage: Storage, path: [any CodingKey], isStringKeyed: Bool, of parent: ValueEncoder) {
        self.codingPath = path
        self.userInfo = parent.userInfo
        self.isStringKeyed = isStringKeyed
        self.storage = storage
        self.record = parent.record
    }
    
    // MARK: - Public
    /// What `value` is written as, which holds its properties by their keys.
    func table(of value: some Encodable) throws -> [String: Value] {
        try write(value)
        guard case let .table(entries) = storage.written else { return [:] }
        
        return entries
    }
    
    func container<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> {
        storage.entries = storage.entries ?? [:]
        
        return KeyedEncodingContainer(KeyedContainer(encoder: self))
    }
    
    func unkeyedContainer() -> any UnkeyedEncodingContainer {
        storage.elements = storage.elements ?? []
        
        return UnkeyedContainer(encoder: self)
    }
    
    func singleValueContainer() -> any SingleValueEncodingContainer {
        SingleValueContainer(encoder: self)
    }
    
    // MARK: - Private
    /// The key `property` is written under.
    private func key(of property: any CodingKey) -> ValueKey {
        let name = property.stringValue
        guard !isStringKeyed else { return ValueKey(stringValue: name) }
        
        record.properties[ValueKey.path(codingPath), default: []].append(name)
        
        return ValueKey(property: name) ?? ValueKey(stringValue: name)
    }
    
    private func write(_ value: some Encodable) throws {
        switch value {
        case let string as String:
            storage.value = .string(string)
            
        case let boolean as Bool:
            storage.value = .boolean(boolean)
            
        case let float as Double:
            storage.value = .float(float)
            
        case let float as Float:
            storage.value = .float(Double(float))
            
        case let integer as any FixedWidthInteger:
            guard let integer = Int(exactly: integer) else {
                let context = EncodingError.Context(codingPath: codingPath, debugDescription: "it is out of range")
                throw EncodingError.invalidValue(value, context)
            }
            
            storage.value = .integer(integer)
            
        default:
            try value.encode(to: self)
        }
    }
    
    private func nothing(at path: [any CodingKey]) -> EncodingError {
        .invalidValue(
            Optional<Value>.none as Any,
            EncodingError.Context(codingPath: path, debugDescription: "TOML has no way to write nothing")
        )
    }
}
