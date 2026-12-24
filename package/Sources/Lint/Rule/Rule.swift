//
//  Rule.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// One sentence of a style, as a function from a subject to the places where the sentence is false.
///
/// The stored properties are the values a repository gives, all or none, under keys made of their names: `max_length`
/// for `maxLength`. They are `let` without a default, none is optional, and none makes the key `off`. A `Path` is
/// written from the folder of the configuration. What a rule does not take it refuses in its `init(from:)`.
public protocol Rule: Codable, Sendable {
    associatedtype Input: Subject
    
    static var description: RuleDescription { get }
    
    /// The rule as it judges where no configuration sets it, or none where its sentence cannot be judged until a
    /// repository gives the values.
    static var standard: Self? { get }
    
    /// The places in `subject` where the sentence is false. All that is known of the repository is in `subject`.
    func findings(in subject: Input) -> [Finding]
}
