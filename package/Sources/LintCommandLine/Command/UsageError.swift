//
//  UsageError.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

/// What was asked on the command line that it does not have.
enum UsageError: Error, Hashable, CustomStringConvertible {
    case commandRequired
    case unknownCommand(String)
    case unknownOption(String)
    case unknownRule(String)
    case unexpectedArgument(String)
    case helpBesideArgument
    
    // MARK: - Property
    var description: String {
        switch self {
        case .commandRequired: "a command is needed; --help tells which there are"
        case let .unknownCommand(name): "there is no command `\(name)`"
        case let .unknownOption(option): "there is no option `\(option)`"
        case let .unknownRule(name): "there is no rule `\(name)`"
        case let .unexpectedArgument(argument): "nothing takes the argument `\(argument)`"
        case .helpBesideArgument: "`--help` stands alone, or alone after a command"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
