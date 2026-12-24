//
//  Configuration.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// One `plumb.toml`: what a repository says of itself to a style, for the folder the file stands in and all below it.
public struct Configuration: Sendable {
    // MARK: - Property
    public static let fileName = "plumb.toml"
    
    /// The place of the file.
    let path: Path
    /// The files to pass over.
    let ignored: [Pattern]
    let sourceRoots: [Pattern]
    let settings: [RuleName: Setting]
    let exceptions: [Exception]
    
    var folder: Path { path.parent ?? .root }
    
    // MARK: - Initializer
    /// Reads `file` against the rules of `style`.
    init(_ file: File, style: Style) throws(ConfigurationError) {
        guard let text = file.text else {
            throw ConfigurationError(path: file.path, reason: "it is not UTF-8")
        }
        
        let document: Value
        do {
            document = try ValueParser().parse(text)
        } catch {
            throw ConfigurationError(path: file.path, line: error.line, reason: error.reason)
        }
        
        do {
            try self.init(document, at: file.path, style: style)
        } catch {
            throw ConfigurationError(path: file.path, reason: error.description)
        }
    }
    
    private init(_ document: Value, at path: Path, style: Style) throws(ValueError) {
        let folder = path.parent ?? .root
        let table = try ValueTable(document, at: "", keys: ["ignored", "source_roots", "rules", "exceptions"])
        
        var exceptions: [Exception] = []
        for (path, value) in try table.elements("exceptions") {
            exceptions.append(try Exception(value, at: path, isAtRoot: folder == .root, style: style))
        }
        
        self.path = path
        self.ignored = try Self.patterns("ignored", in: table)
        self.sourceRoots = try Self.patterns("source_roots", in: table)
        self.settings = try Self.settings(table["rules"] ?? .table([:]), style: style)
        self.exceptions = exceptions
    }
    
    // MARK: - Public
    /// The place of the configuration in `folder`.
    static func path(in folder: Path) -> Path {
        folder.appending(fileName)
    }
    
    /// Whether it names the file at `path` as one to pass over.
    func ignores(_ path: Path) -> Bool {
        ignored.contains { $0.matches(.path(path), from: folder) }
    }
    
    // MARK: - Private
    /// The patterns of files or folders under `key`.
    private static func patterns(_ key: String, in table: ValueTable) throws(ValueError) -> [Pattern] {
        var patterns: [Pattern] = []
        for (path, text) in try table.strings(key) {
            guard let pattern = Pattern(text), !pattern.isContent else {
                throw .invalidValue(key: path, reason: "`\(text)` is no pattern of paths")
            }
            
            patterns.append(pattern)
        }
        
        return patterns
    }
    
    private static func settings(
        _ value: Value,
        style: Style
    ) throws(ValueError) -> [RuleName: Setting] {
        guard case let .table(entries) = value else {
            throw .invalidValue(key: "rules", reason: "it is a table and not \(value.type)")
        }
        
        var settings: [RuleName: Setting] = [:]
        for (name, value) in entries.sorted(by: { $0.key < $1.key }) {
            let key = "rules.\(name)"
            guard let rule = style.rule(named: RuleName(name)) else {
                throw .invalidValue(key: key, reason: "there is no rule `\(name)`")
            }
            
            // A style whose rules have no form is refused before a configuration is read.
            guard let form = try? SettingForm(of: rule) else { continue }
            
            settings[RuleName(name)] = try Setting(value, of: form, at: key)
        }
        
        return settings
    }
}
