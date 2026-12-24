//
//  Path+Codable.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A path is coded as a string, spelled as everywhere, from the folder its document stands in, and names something
/// under that folder.
extension Path: Codable {
    public init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        guard Path(text).text == text, !text.split(separator: "/").contains("..") else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "`\(text)` is no path under the folder of the configuration"
            ))
        }
        
        self = (decoder.userInfo[.folder] as? Path ?? .root).appending(text)
    }
    
    public func encode(to encoder: any Encoder) throws {
        let folder = encoder.userInfo[.folder] as? Path ?? .root
        let names = isUnder(folder) ? names.dropFirst(folder.names.count) : names[...]
        
        var container = encoder.singleValueContainer()
        try container.encode(Path(names.joined(separator: "/")).text)
    }
}
