//
//  SwiftLanguage.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// Reads Swift as the subject every language shares.
///
/// A file depends on another where it names a type that the other alone declares at its top, and where the name cannot
/// be that of a member of a type the file is inside of. Names are looked up in one source root, as in one target.
public struct SwiftLanguage: Language {
    /// The names of the files of one source root, or of those in none.
    private struct Unit {
        var names = TypeNames()
        /// The files each shared name is declared in.
        var homes: [String: Set<Path>] = [:]
    }
    
    /// A type by its name as the files of one source root use it.
    private struct TypeReference: Hashable {
        let name: String
        let root: Path?
    }
    
    // MARK: - Property
    public var extensions: Set<String> { SwiftFile.extensions }
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - Public
    public func sourceFiles(in repository: Repository) throws(ReadFailure) -> ReadResult<SourceFile> {
        let files = repository.subjects(SwiftFile.self).map { (file: $0, names: names(in: $0)) }
        
        var units: [Path?: Unit] = [:]
        for (file, names) in files {
            units[file.root, default: Unit()].names.merge(names)
            for name in names.shared {
                units[file.root, default: Unit()].homes[name, default: []].insert(file.path)
            }
        }
        // A file in no source root is in no unit that a name could be looked up in.
        let homes = units.filter { $0.key != nil }
            .mapValues { $0.homes.compactMapValues { $0.count == 1 ? $0.first : nil } }
        
        return ReadResult(subjects: files.map { file, names in
            SourceFile(
                path: file.path,
                root: file.root,
                text: file.text,
                comments: comments(in: file),
                declarations: declarations(in: file),
                dependencies: homes[file.root].map { homes in
                    let hidden = names.declared.union(members(of: names.supertypes.keys, in: file.root, among: units))
                
                    return dependencies(of: file, homes: homes, hidden: hidden)
                } ?? []
            )
        })
    }
    
    // MARK: - Private
    /// The names of the members that `types` have where the files of `root` use them, inherited ones included. Inside
    /// them such a name need not mean what it does at the top.
    private func members(
        of types: some Sequence<String>,
        in root: Path?,
        among units: [Path?: Unit]
    ) -> Set<String> {
        var found: Set<String> = []
        var visited: Set<TypeReference> = []
        var waiting = types.map { TypeReference(name: $0, root: root) }
        while let type = waiting.popLast() {
            // A type that no file of the unit declares is of another, and any of them can extend it.
            let isOwn = units[type.root]?.names.shared.contains(type.name) == true
            for root in isOwn ? [type.root] : Array(units.keys) {
                guard
                    visited.insert(TypeReference(name: type.name, root: root)).inserted,
                    let names = units[root]?.names
                else { continue }
                
                found.formUnion(names.members[type.name] ?? [])
                waiting += (names.supertypes[type.name] ?? []).map { TypeReference(name: $0, root: root) }
            }
        }
        
        return found
    }
    
    private func names(in file: SwiftFile) -> TypeNames {
        let collector = TypeNameCollector()
        collector.walk(file.tree)
        
        return collector.names
    }
    
    private func declarations(in file: SwiftFile) -> [Declaration] {
        let collector = DeclarationCollector(file: file)
        collector.walk(file.tree)
        
        return collector.declarations
    }
    
    private func comments(in file: SwiftFile) -> [Comment] {
        let collector = CommentCollector(file: file)
        collector.walk(file.tree)
        
        return collector.comments
    }
    
    private func dependencies(of file: SwiftFile, homes: [String: Path], hidden: Set<String>) -> [Dependency] {
        let collector = DependencyCollector(file: file, homes: homes, hidden: hidden)
        collector.walk(file.tree)
        
        return collector.dependencies
    }
}
