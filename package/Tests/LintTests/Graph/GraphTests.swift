//
//  GraphTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
import Testing

@Suite("Graph")
struct GraphTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Nodes that reach one another are one component, and the rest are alone")
    func findsComponents() {
        // Given
        let sut = Graph(edges: ["a": ["b"], "b": ["c"], "c": ["a", "d"], "d": ["e"], "e": ["d"], "f": ["a"]])
        
        // When
        let components = sut.stronglyConnectedComponents
        
        // Then
        #expect(components == [["a", "b", "c"], ["d", "e"], ["f"]])
    }
    
    @Test("Two ways to one node make no circle")
    func keepsDiamondApart() {
        // Given
        let sut = Graph(edges: ["a": ["b", "c"], "b": ["d"], "c": ["d"]])
        
        // When
        let components = sut.stronglyConnectedComponents
        
        // Then
        #expect(components == [["a"], ["b"], ["c"], ["d"]])
    }
    
    // MARK: - Public
    // MARK: - Private
}
