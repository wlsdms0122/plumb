//
//  CommitType.swift
//  JSilverStyle
//
//  Created by JSilver on 12/27/26.
//

/// What a commit does, as its title says it.
enum CommitType: String, CaseIterable {
    case feat
    case fix
    case refac
    case test
    case chore
    case build
    case document = "docs"
    
    // MARK: - Property
    var emoji: String {
        switch self {
        case .feat: "✨"
        case .fix: "🐛"
        case .refac: "♻️"
        case .test: "✅"
        case .chore: "🧹"
        case .build: "⚙️"
        case .document: "📝"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
