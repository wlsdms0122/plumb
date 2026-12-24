//
//  ConfigurationTree.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The configurations of a repository, each of which holds in its folder and in everything below it.
public struct ConfigurationTree: Sendable {
    // MARK: - Property
    /// Those that are read, in the order of their places.
    let configurations: [Configuration]
    /// The files that are passed over.
    let ignored: Set<Path>
    /// The folders that a pattern of source roots matches.
    let sourceRoots: Set<Path>
    /// The folders all of whose files are passed over.
    private let ignoredFolders: Set<Path>
    /// What sets each rule, the configuration of an inner folder before that of a folder around it.
    private let settings: [RuleName: [(setting: Setting, configuration: Configuration)]]
    
    // MARK: - Initializer
    /// Reads the configurations in `tree`, which has every file, those to pass over included.
    public init(of tree: WorkingTree, style: Style) throws(ConfigurationTreeError) {
        let configurations = try Self.configurations(in: tree, style: style)
        let ignored = Set(tree.paths.filter { path in configurations.contains { $0.ignores(path) } })
        let folders = tree.removing(ignored).folders
        let settings = configurations.flatMap { configuration in
            configuration.settings.map { (name: $0.key, value: (setting: $0.value, configuration: configuration)) }
        }
        
        self.configurations = configurations.sorted { $0.path < $1.path }
        self.ignored = ignored
        self.ignoredFolders = tree.folders.subtracting(folders)
        self.sourceRoots = try Self.sourceRoots(of: configurations, among: folders)
        self.settings = Dictionary(grouping: settings, by: \.name).mapValues { settings in
            settings.map(\.value).sorted {
                $0.configuration.folder.names.count > $1.configuration.folder.names.count
            }
        }
    }
    
    // MARK: - Public
    /// The setting in force at `place` for the rule `name` and the configuration that gives it, or none where no
    /// configuration sets the rule there.
    public func setting(of name: RuleName, at place: Place) -> (setting: Setting, configuration: Path)? {
        settings[name]?
            .first { place.isUnder($0.configuration.folder) }
            .map { ($0.setting, $0.configuration.path) }
    }
    
    /// Whether nothing at `path` is judged: it is a file that is passed over, or a folder with no other in it.
    public func isIgnored(_ path: Path) -> Bool {
        ignored.contains(path) || ignoredFolders.contains(path)
    }
    
    // MARK: - Private
    /// Reads from the root down. One that a configuration above it ignores says nothing, however it is written.
    private static func configurations(
        in tree: WorkingTree,
        style: Style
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
                configurations.append(try configuration(at: path, in: tree, style: style))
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
        style: Style
    ) throws(ConfigurationError) -> Configuration {
        let file: File?
        do {
            file = try tree.file(at: path)
        } catch {
            throw ConfigurationError(path: path, reason: error.reason)
        }
        
        return try Configuration(file ?? File(path: path, text: ""), style: style)
    }
    
    private static func sourceRoots(
        of configurations: [Configuration],
        among folders: Set<Path>
    ) throws(ConfigurationTreeError) -> Set<Path> {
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
        guard errors.isEmpty else { throw ConfigurationTreeError(errors) }
        
        return roots
    }
}
