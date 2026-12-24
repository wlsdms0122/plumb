//
//  ModuleGraph.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The folders side by side in one folder of a source root, and which of them depends on which. There is one for each
/// folder with folders right below it.
public struct ModuleGraph: Subject {
    private struct Edge: Hashable {
        let source: Path
        let target: Path
    }
    
    // MARK: - Property
    /// The folder that holds them. A file right below it is in none of them.
    public let folder: Path
    public let folders: [Path]
    /// By source, then by target.
    public let dependencies: [ModuleDependency]
    
    public var place: Place { .path(folder) }
    
    public var graph: Graph<Path> {
        var edges: [Path: Set<Path>] = [:]
        for dependency in dependencies {
            edges[dependency.source, default: []].insert(dependency.target)
        }
        
        return Graph(edges: edges)
    }
    
    // MARK: - Initializer
    init(folder: Path, folders: [Path], dependencies: [ModuleDependency]) {
        self.folder = folder
        self.folders = folders
        self.dependencies = dependencies.sorted { ($0.source, $0.target) < ($1.source, $1.target) }
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<ModuleGraph> {
        // Two files are in folders side by side in one folder alone, the innermost that holds both.
        var uses: [Path: [Edge: [ModuleDependency.Use]]] = [:]
        for file in repository.subjects(SourceFile.self) {
            for dependency in file.dependencies {
                let folder = file.path.nearestFolder(holding: dependency.target)
                guard
                    let source = folder.child(toward: file.path), source != file.path,
                    let target = folder.child(toward: dependency.target), target != dependency.target
                else { continue }
                
                let use = ModuleDependency.Use(
                    path: file.path,
                    line: dependency.line,
                    target: dependency.target,
                    name: dependency.name
                )
                uses[folder, default: [:]][Edge(source: source, target: target), default: []].append(use)
            }
        }
        
        let folders = repository.subjects(Folder.self).filter { $0.root != nil && !$0.folders.isEmpty }
        
        return ReadResult(subjects: folders.map { folder in
            ModuleGraph(
                folder: folder.path,
                folders: folder.folders,
                dependencies: (uses[folder.path] ?? [:]).map { edge, uses in
                    ModuleDependency(source: edge.source, target: edge.target, uses: uses)
                }
            )
        })
    }
    
    // MARK: - Private
}
