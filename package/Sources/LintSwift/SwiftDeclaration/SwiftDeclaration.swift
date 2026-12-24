//
//  SwiftDeclaration.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A type with all that the repository writes of it: its declaration and its extensions, wherever they are.
///
/// There is one for each type that is declared, and one for each source root that extends a type from elsewhere. An
/// extension is in none where the repository declares its type more than once and nothing tells which is meant.
public struct SwiftDeclaration: Subject {
    private struct Key: Hashable {
        /// The file of the type, or where the repository does not declare it the source root of the extension.
        let home: Path?
        let name: String
    }
    
    // MARK: - Property
    /// Its name after those of the types around it.
    public let name: String
    /// None where the repository does not declare it, as `String`.
    public let type: SwiftType?
    public let extensions: [SwiftExtension]
    /// Where it is a protocol, the extensions that have other types conform to it.
    public let conformances: [SwiftExtension]
    /// The types of the repository that its extensions name, each by the name it is written by.
    public let namedTypes: [String: SwiftType]
    public let place: Place
    
    // MARK: - Initializer
    /// None without a declaration or an extension to stand at.
    init?(
        name: String,
        type: SwiftType?,
        extensions: [SwiftExtension],
        conformances: [SwiftExtension],
        namedTypes: [String: SwiftType]
    ) {
        let paths = [type?.file.path].compactMap(\.self) + (extensions + conformances).map(\.file.path)
        guard let first = paths.first else { return nil }
        
        self.name = name
        self.type = type
        self.extensions = extensions
        self.conformances = conformances
        self.namedTypes = namedTypes
        self.place = .path(
            paths.filter { $0 != first }.map(first.nearestFolder).min { $0.names.count < $1.names.count } ?? first
        )
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftDeclaration> {
        let types = repository.subjects(SwiftType.self)
        let table = TypeTable.shared(by: repository)
        let typesByNode = Dictionary(types.map { ($0.declaration.id, $0) }) { first, _ in first }
        
        var declared: [Key: SwiftType] = [:]
        var keys: [Key] = []
        for type in types {
            guard let name = type.fullName else { continue }
            
            let key = Key(home: type.file.path, name: name)
            if declared.updateValue(type, forKey: key) == nil {
                keys.append(key)
            }
        }
        
        var extensions: [Key: [SwiftExtension]] = [:]
        var conformances: [Key: [SwiftExtension]] = [:]
        for written in repository.subjects(SwiftOutline.self).flatMap(\.extensions) {
            for name in written.protocols {
                let found = table.type(named: name, at: written.declaration.extendedType, in: written.file)
                if let type = found.declaration {
                    conformances[Key(home: type.file.path, name: type.fullName ?? name), default: []].append(written)
                }
            }
            
            let key: Key
            switch table.type(named: written.typeName, at: written.declaration.extendedType, in: written.file) {
            case let .declared(found):
                key = Key(home: found.file.path, name: found.fullName ?? written.typeName)
                
            case .outside:
                key = Key(home: written.file.root, name: written.typeName)
                
            case .unsettled:
                continue
            }
            if declared[key] == nil, extensions[key] == nil {
                keys.append(key)
            }
            extensions[key, default: []].append(written)
        }
        
        return ReadResult(subjects: keys.compactMap { key in
            let own = extensions[key] ?? []
            var named: [String: SwiftType] = [:]
            for written in own {
                for name in written.typeNames {
                    let found = table.type(named: name, at: written.declaration.memberBlock.members, in: written.file)
                    if let type = found.declaration.flatMap({ typesByNode[$0.node.id] }) {
                        named[name] = type
                    }
                }
            }
            
            return SwiftDeclaration(
                name: key.name,
                type: declared[key],
                extensions: own,
                conformances: conformances[key] ?? [],
                namedTypes: named
            )
        })
    }
    
    // MARK: - Private
}
