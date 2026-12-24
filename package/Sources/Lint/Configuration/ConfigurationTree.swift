//
//  ConfigurationTree.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The configurations of a repository, each of which holds in its folder and in everything below it.
public struct ConfigurationTree: Sendable {
    // MARK: - Property
    /// What has the rules of the run.
    let sources: [any RuleSource]
    /// Those that are read, in the order of their places.
    let configurations: [Configuration]
    /// The files that are passed over.
    let ignored: Set<Path>
    /// The folders that a pattern of source roots matches.
    let sourceRoots: Set<Path>
    /// The folders all of whose files are passed over.
    private let ignoredFolders: Set<Path>
    let settings: SettingTable
    
    /// The rules of the run.
    public var declarations: [RuleDeclaration] { sources.flatMap(\.declarations) }
    
    // MARK: - Initializer
    /// Reads the configurations in `tree`, which has every file, those to pass over included.
    /// - Parameter sources: What has the rules there are whatever the repository holds.
    init(of tree: WorkingTree, sources: [any RuleSource]) throws {
        let configurations = try Self.configurations(in: tree, rules: sources.flatMap(\.declarations))
        let ignored = Set(tree.paths.filter { path in configurations.contains { $0.ignores(path) } })
        let folders = tree.removing(ignored).folders
        let settings = SettingTable(configurations.flatMap { configuration in
            configuration.settings.map { SettingEntry(rule: $0.key, folder: configuration.folder, setting: $0.value) }
        })
        
        // Each of these rests on every configuration being read.
        let (sourceRoots, rootErrors) = Self.sourceRoots(of: configurations, among: folders)
        let valueErrors = try sources.flatMap { try $0.refusals(of: settings) }.map { refusal in
            ConfigurationError(path: Configuration.path(in: refusal.folder), reason: refusal.reason)
        }
        let errors = valueErrors + rootErrors
        guard errors.isEmpty else { throw ConfigurationTreeError(errors) }
        
        self.sources = sources
        self.configurations = configurations.sorted { $0.path < $1.path }
        self.ignored = ignored
        self.ignoredFolders = tree.folders.subtracting(folders)
        self.sourceRoots = sourceRoots
        self.settings = settings
    }
    
    // MARK: - Public
    /// The setting in force at `place` for the rule `name` and the configuration that gives it, or none where no
    /// configuration sets the rule there.
    public func setting(of name: RuleName, at place: Place) -> (setting: Setting, configuration: Path)? {
        settings.entry(of: name, at: place).map { ($0.setting, Configuration.path(in: $0.folder)) }
    }
    
    /// Whether nothing at `path` is judged: it is a file that is passed over, or a folder with no other in it.
    public func isIgnored(_ path: Path) -> Bool {
        ignored.contains(path) || ignoredFolders.contains(path)
    }
    
    // MARK: - Private
    /// Reads from the root down. One that a configuration above it ignores says nothing, however it is written.
    private static func configurations(
        in tree: WorkingTree,
        rules: [RuleDeclaration]
    ) throws(ConfigurationTreeError) -> [Configuration] {
        let paths = tree.paths
            .filter { $0.name == Configuration.fileName }
            .sorted { $0.names.count < $1.names.count }
        
        var configurations: [Configuration] = []
        var errors: [ConfigurationError] = []
        for path in paths {
            // What a configuration that does not read would ignore is not known.
            let isUnderError = errors.contains { path.isUnder($0.path.parent ?? .root) }
            guard !isUnderError, !configurations.contains(where: { $0.ignores(path) }) else { continue }
            
            do {
                configurations.append(try configuration(at: path, in: tree, rules: rules))
            } catch {
                errors.append(error)
            }
        }
        guard errors.isEmpty else { throw ConfigurationTreeError(errors) }
        
        return configurations
    }
    
    private static func configuration(
        at path: Path,
        in tree: WorkingTree,
        rules: [RuleDeclaration]
    ) throws(ConfigurationError) -> Configuration {
        let file: File?
        do {
            file = try tree.file(at: path)
        } catch {
            throw ConfigurationError(path: path, reason: error.reason)
        }
        
        let folder = path.parent ?? .root
        let present = rules.filter { folder.isUnder($0.folder) }.map { ($0.name, $0) }
        
        return try Configuration(
            file ?? File(path: path, text: ""),
            rules: Dictionary(present) { first, _ in first }
        )
    }
    
    /// The folders that the patterns match, and the configurations with one that matches none.
    private static func sourceRoots(
        of configurations: [Configuration],
        among folders: Set<Path>
    ) -> (Set<Path>, [ConfigurationError]) {
        var roots: Set<Path> = []
        var errors: [ConfigurationError] = []
        for configuration in configurations {
            let matches = configuration.sourceRoots.map { pattern in
                (pattern, folders.filter { pattern.matches(.path($0), from: configuration.folder) })
            }
            roots.formUnion(matches.flatMap(\.1))
            if let (pattern, _) = matches.first(where: \.1.isEmpty) {
                let reason = "no folder is the source root `\(pattern)`"
                errors.append(ConfigurationError(path: configuration.path, reason: reason))
            }
        }
        
        return (roots, errors)
    }
}
