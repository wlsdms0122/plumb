//
//  Path.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A file or a folder of a repository, by the names on the way to it from the root: `package/Sources/Lint`.
///
/// It is coded as a string, spelled as everywhere, from the folder its document stands in, and names something under
/// that folder.
public struct Path: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    // MARK: - Property
    public static let root = Path("")
    
    /// The names with a `/` between them. The root has none.
    private let joined: String
    
    /// How it is written. The root is `.`, and a path that would read as the place of a content has `./` before it.
    public var text: String {
        guard !joined.isEmpty else { return "." }
        
        return Place.isContent(joined) ? "./\(joined)" : joined
    }
    
    public var description: String { text }
    
    /// The names of the folders on the way and its own.
    public var names: [Substring] {
        joined.split(separator: "/")
    }
    
    /// The last name: a file's with its extension, or a folder's. That of the root is `.`.
    public var name: String {
        names.last.map(String.init) ?? text
    }
    
    /// What follows the last `.` of its name.
    public var fileExtension: String? {
        let parts = name.split(separator: ".", omittingEmptySubsequences: false)
        
        return parts.count > 1 ? parts.last.map(String.init) : nil
    }
    
    /// The folder that holds it. The root has none.
    public var parent: Path? {
        guard self != .root else { return nil }
        guard let slash = joined.lastIndex(of: "/") else { return .root }
        
        return Path(joined: String(joined[..<slash]))
    }
    
    // MARK: - Initializer
    public init(_ text: String) {
        self.init(joined: text.split(separator: "/").filter { $0 != "." }.joined(separator: "/"))
    }
    
    /// The path that is written `text`, or none where no path is.
    public init?(spelled text: String) {
        let path = Path(text)
        guard path.text == text, !path.names.contains("..") else { return nil }
        
        self = path
    }
    
    public init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        guard Path(spelled: text) != nil else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "`\(text)` is no path under the folder it is written from"
            ))
        }
        
        self = (decoder.userInfo[.folder] as? Path ?? .root).appending(text)
    }
    
    private init(joined: String) {
        self.joined = joined
    }
    
    // MARK: - Public
    public func encode(to encoder: any Encoder) throws {
        let folder = encoder.userInfo[.folder] as? Path ?? .root
        let names = isUnder(folder) ? names.dropFirst(folder.names.count) : names[...]
        
        var container = encoder.singleValueContainer()
        try container.encode(Path(names.joined(separator: "/")).text)
    }
    
    /// By their bytes in UTF-8.
    public static func < (left: Path, right: Path) -> Bool {
        left.text.utf8.lexicographicallyPrecedes(right.text.utf8)
    }
    
    /// Whether it is `path` or something inside it, at any depth.
    public func isUnder(_ path: Path) -> Bool {
        self == path || isInside(path)
    }
    
    /// Whether `folder` holds it, at any depth. A path is not inside itself.
    public func isInside(_ folder: Path) -> Bool {
        guard folder != .root else { return self != .root }
        
        return joined.hasPrefix(folder.joined + "/")
    }
    
    /// The one right below it on the way to `path`, or none where `path` is not inside it.
    public func child(toward path: Path) -> Path? {
        guard path.isInside(self) else { return nil }
        
        return Path(joined: path.names.prefix(names.count + 1).joined(separator: "/"))
    }
    
    /// The innermost folder that holds both it and `other`.
    public func nearestFolder(holding other: Path) -> Path {
        let shared = zip(names.dropLast(), other.names.dropLast()).prefix { $0 == $1 }
        
        return Path(joined: shared.map(\.0).joined(separator: "/"))
    }
    
    /// What `text` names from here.
    public func appending(_ text: String) -> Path {
        Path("\(joined)/\(text)")
    }
    
    // MARK: - Private
}
