//
//  TypeTable.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// Which type a name means where a Swift file writes it, as far as the text of the repository tells.
///
/// It is looked for from the inside out, as the compiler does: in the functions and types around it, the file, its
/// source root and the units it imports. A type knows its parameters first, then its members and those of the class
/// above it. What it has from a protocol alone comes last, and what is private in another file is no answer.
struct TypeTable: Subject {
    /// A type by its full name in the file that declares it, or one from outside the repository in no file.
    private struct Key: Hashable {
        let home: Path?
        let name: String
    }
    
    /// A member looked for in a type, so that none is looked for twice in types that inherit from each other.
    private struct Query: Hashable {
        let name: String
        let type: Key
    }
    
    /// A member that a type has.
    private struct Member {
        let resolution: TypeResolution
        /// Whether a type that is no protocol has it from one.
        let isByProtocol: Bool
    }
    
    /// A type or an extension around a name, where that can be a member of the type.
    private struct Surrounding {
        /// None where a function declares the type.
        let type: Key?
        /// The bytes where a parameter of it is known.
        let range: Range<Int>
        /// The bytes between its braces, where what it declares is known.
        let body: Range<Int>
    }
    
    /// The name of what a type inherits from, at the place that says so.
    private struct Supertype {
        let name: String
        let node: Syntax
        let file: SwiftFile
    }
    
    // MARK: - Property
    private let files: [Path: SwiftFile]
    /// Every name of a type.
    private let names: Set<String>
    /// The declarations of each file by their names.
    private let inFile: [Path: [String: [TypeDeclaration]]]
    /// The declarations by their full names and their source roots.
    private let inRoot: [String: [Path?: [TypeDeclaration]]]
    /// The declarations in each type, by it or by an extension of it, by their names.
    private var members: [Key: [String: [TypeDeclaration]]] = [:]
    /// The source roots by the names of their units.
    private let roots: [String: [Path]]
    /// The source roots that each file imports.
    private let imported: [Path: [Path]]
    /// The types that the extensions are of.
    private var extended: [SyntaxIdentifier: Key] = [:]
    private var supertypes: [Key: [Supertype]] = [:]
    /// The types that are protocols.
    private var protocols: Set<Key> = []
    
    var place: Place { .path(.root) }
    
    // MARK: - Initializer
    init(_ files: [SwiftFile]) {
        let collectors = files.map { file in
            let collector = TypeDeclarationCollector(file: file)
            collector.walk(file.tree)
            
            return (file: file, collector: collector)
        }
        let declarations = collectors.flatMap(\.collector.declarations)
        let roots = Dictionary(grouping: Set(files.compactMap(\.root)).sorted(), by: \.name)
        
        var inRoot: [String: [Path?: [TypeDeclaration]]] = [:]
        for declaration in declarations {
            if let name = declaration.fullName {
                inRoot[name, default: [:]][declaration.file.root, default: []].append(declaration)
            }
        }
        
        self.files = Dictionary(files.map { ($0.path, $0) }) { first, _ in first }
        self.names = Set(declarations.map(\.name))
        self.inFile = Dictionary(
            collectors.map { ($0.file.path, Dictionary(grouping: $0.collector.declarations, by: \.name)) }
        ) { first, _ in first }
        self.inRoot = inRoot
        self.roots = roots
        self.imported = Dictionary(files.map { file in
            (file.path, file.imports.flatMap { roots[$0] ?? [] }.filter { $0 != file.root })
        }) { first, _ in first }
        
        for declaration in declarations where declaration.kind == .nominal {
            let key = key(of: declaration)
            supertypes[key, default: []] += written(on: declaration.node, in: declaration.file)
            if declaration.node.is(ProtocolDeclSyntax.self) {
                protocols.insert(key)
            }
        }
        addExtensions(collectors.flatMap { file, collector in collector.extensions.map { ($0, file) } }, declarations)
    }
    
    // MARK: - Public
    static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<TypeTable> {
        ReadResult(subjects: [TypeTable(repository.subjects(SwiftFile.self))])
    }
    
    /// The one of `repository`.
    static func shared(by repository: Repository) -> TypeTable {
        repository.subjects(TypeTable.self).first ?? TypeTable([])
    }
    
    /// Whether some type goes by `name`.
    func has(_ name: String) -> Bool {
        names.contains(name)
    }
    
    /// Whether `file` declares a type called `name`, at its top or not.
    func has(_ name: String, in file: SwiftFile) -> Bool {
        inFile[file.path]?[name] != nil
    }
    
    /// What gives `name` its meaning at `node`: a type, an alias of one or a parameter for one.
    func declaration(named name: String, at node: some SyntaxProtocol, in file: SwiftFile) -> TypeResolution {
        var visited: Set<Query> = []
        
        return declaration(named: name, at: Syntax(node), in: file, visited: &visited)
    }
    
    /// The type that `name` means at `node`, what an alias stands for included.
    func type(named name: String, at node: some SyntaxProtocol, in file: SwiftFile) -> TypeResolution {
        var visited: Set<Query> = []
        
        return type(named: name, at: Syntax(node), in: file, visited: &visited)
    }
    
    /// Whether the type that `node` declares in `file` has a type called `name` in it, by an extension or not.
    func hasMember(_ name: String, in node: some SyntaxProtocol, of file: SwiftFile) -> Bool {
        guard let type = node.fullTypeName else { return has(name, in: file) }
        
        return members[Key(home: file.path, name: type)]?[name] != nil
    }
    
    /// What the type that `node` declares in `file` inherits from.
    func ancestry(of node: some SyntaxProtocol, in file: SwiftFile) -> TypeAncestry {
        let key = node.fullTypeName.map { Key(home: file.path, name: $0) }
        var ancestry = TypeAncestry()
        var visited: Set<Key> = []
        var waiting = key.flatMap { supertypes[$0] } ?? written(on: Syntax(node), in: file)
        while let current = waiting.popLast() {
            ancestry.names.insert(current.name)
            guard let found = type(named: current.name, at: current.node, in: current.file).declaration else {
                ancestry.outside.insert(current.name)
                continue
            }
            
            let next = self.key(of: found)
            if visited.insert(next).inserted {
                waiting += supertypes[next] ?? []
            }
        }
        
        return ancestry
    }
    
    // MARK: - Private
    /// Adds what `extensions` give the types they are of, and the members of all types.
    ///
    /// One of `Element.Frame` is told only once the members of `Element` are, those by an extension included. So they
    /// are taken by the number of parts of their names, and after each number come the members that they add.
    private mutating func addExtensions(
        _ extensions: [(node: ExtensionDeclSyntax, file: SwiftFile)],
        _ declarations: [TypeDeclaration]
    ) {
        let inGroup = Dictionary(grouping: declarations.filter { $0.fullName != nil }) { group(of: $0)?.id }
        for own in inGroup.values {
            guard
                let first = own.first, let group = group(of: first), !group.is(ExtensionDeclSyntax.self),
                let name = group.fullTypeName
            else { continue }
            
            addMembers(own, to: Key(home: first.file.path, name: name))
        }
        
        let byParts = Dictionary(grouping: extensions) { $0.node.extendedType.name?.split(separator: ".").count ?? 0 }
        for (_, extensions) in byParts.sorted(by: { $0.key < $1.key }) {
            for (node, file) in extensions {
                guard let name = node.extendedType.name else { continue }
                
                let key = key(of: type(named: name, at: node.extendedType, in: file), or: name)
                extended[node.id] = key
                supertypes[key, default: []] += written(on: Syntax(node), in: file)
            }
            for (node, _) in extensions {
                if let key = extended[node.id] {
                    addMembers(inGroup[node.id] ?? [], to: key)
                }
            }
        }
    }
    
    private mutating func addMembers(_ declarations: [TypeDeclaration], to type: Key) {
        for declaration in declarations {
            members[type, default: [:]][declaration.name, default: []].append(declaration)
        }
    }
    
    /// The type or the extension that `declaration` is in, or is a parameter of.
    private func group(of declaration: TypeDeclaration) -> Syntax? {
        sequence(first: declaration.node, next: \.parent).dropFirst().first { $0.isProtocol(DeclGroupSyntax.self) }
    }
    
    private func key(of declaration: TypeDeclaration) -> Key {
        Key(home: declaration.file.path, name: declaration.fullName ?? declaration.name)
    }
    
    /// The key of what is found, or that of a type from outside called `name`.
    private func key(of resolution: TypeResolution, or name: String) -> Key {
        resolution.declaration.map { key(of: $0) } ?? Key(home: nil, name: name)
    }
    
    /// What the declaration or the extension `node` says its type inherits from.
    private func written(on node: Syntax, in file: SwiftFile) -> [Supertype] {
        guard let group = node.asProtocol(DeclGroupSyntax.self), let clause = group.inheritanceClause else { return [] }
        
        return group.inheritedTypes.map { Supertype(name: $0, node: Syntax(clause), file: file) }
    }
    
    private func type(
        named name: String,
        at node: Syntax,
        in file: SwiftFile,
        visited: inout Set<Query>
    ) -> TypeResolution {
        nominal(declaration(named: name, at: node, in: file, visited: &visited), visited: &visited)
    }
    
    /// The type that what is found stands for. A parameter stands for none that is known.
    private func nominal(_ resolution: TypeResolution, visited: inout Set<Query>) -> TypeResolution {
        guard let found = resolution.declaration, found.kind != .nominal else { return resolution }
        guard
            let alias = found.node.as(TypeAliasDeclSyntax.self), let name = alias.initializer.value.name,
            visited.insert(Query(name: name, type: key(of: found))).inserted
        else { return .outside }
        
        return type(named: name, at: Syntax(alias.initializer), in: found.file, visited: &visited)
    }
    
    /// A name of parts, as `Element.Frame`, is a member of what its first part means. Where that is not told, it is the
    /// type of the whole name, or `Frame` of the unit `Element`.
    private func declaration(
        named name: String,
        at node: Syntax,
        in file: SwiftFile,
        visited: inout Set<Query>
    ) -> TypeResolution {
        let parts = name.split(separator: ".").map(String.init)
        guard let first = parts.first else { return .outside }
        
        var found = simple(first, at: node, in: file, visited: &visited)
        guard parts.count > 1 else { return found }
        
        // What one that is not told stands for is told by its name alone.
        let isTold = found.declaration != nil
        for (index, part) in parts.enumerated().dropFirst() {
            found = nominal(found, visited: &visited)
            guard found.declaration != nil || found.isOutside else { break }
            
            let owner = key(of: found, or: parts[..<index].joined(separator: "."))
            found = member(part, of: owner, for: file, visited: &visited)?.resolution ?? .outside
        }
        guard found.declaration == nil else { return found }
        
        let rest = parts.dropFirst().joined(separator: ".")
        let ofUnit = TypeResolution((roots[first] ?? []).flatMap { visible(rest, in: $0, for: file) })
        let others = [isTold ? found : lookUp(name, from: file, for: file), ofUnit, found]
        
        return others.first { $0.declaration != nil } ?? others.first { !$0.isOutside } ?? .outside
    }
    
    private func simple(
        _ name: String,
        at node: Syntax,
        in file: SwiftFile,
        visited: inout Set<Query>
    ) -> TypeResolution {
        guard has(name) else { return .outside }
        
        let position = file.range(of: node).lowerBound
        let own = (inFile[file.path]?[name] ?? []).filter { $0.scope.contains(position) }
        var last: TypeResolution = .outside
        for surrounding in surroundings(of: node, in: file) {
            let near = nearest(of: own, in: surrounding)
            guard near.isEmpty else { return TypeResolution(near) }
            guard
                let type = surrounding.type, let found = member(name, of: type, for: file, visited: &visited)
            else { continue }
            guard found.isByProtocol else { return found.resolution }
            
            last = last.isOutside ? found.resolution : last
        }
        
        let near = nearest(of: own)
        let found = near.isEmpty ? lookUp(name, from: file, for: file) : TypeResolution(near)
        
        return found.isOutside ? last : found
    }
    
    /// Those of `candidates` that the smallest part of the file knows.
    private func nearest(of candidates: [TypeDeclaration]) -> [TypeDeclaration] {
        let least = candidates.map(\.scope.count).min()
        
        return candidates.filter { $0.scope.count == least }
    }
    
    /// Those of `candidates` that `surrounding` declares, or a function in it. It knows its parameters first.
    private func nearest(of candidates: [TypeDeclaration], in surrounding: Surrounding) -> [TypeDeclaration] {
        let inside = nearest(of: candidates.filter { $0.scope.count < surrounding.body.count })
        let parameters = candidates.filter { $0.scope == surrounding.range }
        
        return [inside, parameters].first { !$0.isEmpty } ?? candidates.filter { $0.scope == surrounding.body }
    }
    
    /// The types whose members are known at `node`, the innermost first. Those of a type are not known in what says of
    /// it what it inherits or extends.
    private func surroundings(of node: Syntax, in file: SwiftFile) -> [Surrounding] {
        var surroundings: [Surrounding] = []
        var current = node
        while let parent = current.parent {
            defer { current = parent }
            guard
                let group = parent.asProtocol(DeclGroupSyntax.self), current.id != group.inheritanceClause?.id,
                current.id != parent.as(ExtensionDeclSyntax.self)?.extendedType.id
            else { continue }
            
            surroundings.append(Surrounding(
                type: parent.is(ExtensionDeclSyntax.self)
                    ? extended[parent.id]
                    : parent.fullTypeName.map { Key(home: file.path, name: $0) },
                range: file.range(of: parent),
                body: file.range(of: group.memberBlock)
            ))
        }
        
        return surroundings
    }
    
    /// The member called `name` of `type`, or of what that inherits from, as `file` knows it.
    private func member(
        _ name: String,
        of type: Key,
        for file: SwiftFile,
        visited: inout Set<Query>
    ) -> Member? {
        guard visited.insert(Query(name: name, type: type)).inserted else { return nil }
        
        let known = [file.root, type.home.flatMap { files[$0]?.root }] + (imported[file.path] ?? [])
        let own = (members[type]?[name] ?? []).filter { member in
            member.file.path == file.path || !member.isPrivate && known.contains(member.file.root)
        }
        guard own.isEmpty else {
            let near = own.filter { $0.file.path == file.path }
            
            return Member(resolution: TypeResolution(near.isEmpty ? own : near), isByProtocol: false)
        }
        
        var last: Member?
        for supertype in supertypes[type] ?? [] {
            let found = self.type(named: supertype.name, at: supertype.node, in: supertype.file, visited: &visited)
            let key = key(of: found, or: supertype.name)
            guard let inherited = member(name, of: key, for: file, visited: &visited) else { continue }
            guard inherited.isByProtocol || protocols.contains(key) && !protocols.contains(type) else {
                return inherited
            }
            
            last = last ?? Member(resolution: inherited.resolution, isByProtocol: true)
        }
        
        return last
    }
    
    /// What goes by `fullName` in `home`, in the source root of that or in one that it imports, as `file` knows it.
    private func lookUp(_ fullName: String, from home: SwiftFile, for file: SwiftFile) -> TypeResolution {
        guard inRoot[fullName] != nil else { return .outside }
        
        let near = visible(fullName, in: home.root, for: file)
        let own = near.filter { $0.file.path == home.path }
        guard own.isEmpty else { return TypeResolution(own) }
        guard home.root == nil || near.isEmpty else { return TypeResolution(near) }
        
        return TypeResolution((imported[home.path] ?? []).flatMap { visible(fullName, in: $0, for: file) })
    }
    
    private func visible(_ fullName: String, in root: Path?, for file: SwiftFile) -> [TypeDeclaration] {
        (inRoot[fullName]?[root] ?? []).filter { !$0.isPrivate || $0.file.path == file.path }
    }
}
