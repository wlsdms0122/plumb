//
//  MarkReader.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Reads the marks written between the members of a type.
struct MarkReader {
    // MARK: - Property
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
    }
    
    // MARK: - Public
    func marks(in block: MemberBlockSyntax) -> [Mark] {
        (openings(of: block.members) + [block.rightBrace]).flatMap(marks(before:))
    }
    
    // MARK: - Private
    /// The first token of each member, those between `#if` and `#endif` included.
    private func openings(of members: MemberBlockItemListSyntax) -> [TokenSyntax] {
        members.flatMap { member -> [TokenSyntax] in
            guard let condition = member.decl.as(IfConfigDeclSyntax.self) else {
                return [member.firstToken(viewMode: .sourceAccurate)].compactMap(\.self)
            }
            
            let clauses = condition.clauses.flatMap { clause -> [TokenSyntax] in
                guard case let .decls(members) = clause.elements else { return [clause.poundKeyword] }
                
                return [clause.poundKeyword] + openings(of: members)
            }
            
            return clauses + [condition.poundEndif]
        }
    }
    
    private func marks(before token: TokenSyntax) -> [Mark] {
        var position = token.position
        var marks: [Mark] = []
        for piece in token.leadingTrivia {
            if case let .lineComment(text) = piece, let mark = Mark(comment: text, line: file.line(at: position)) {
                marks.append(mark)
            }
            position += piece.sourceLength
        }
        
        return marks
    }
}
