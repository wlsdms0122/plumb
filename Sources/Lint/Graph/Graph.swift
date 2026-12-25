//
//  Graph.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A directed graph.
public struct Graph<Node: Hashable & Comparable & Sendable>: Sendable {
    /// The state of one walk of Tarjan's algorithm.
    private struct Walk {
        var index: [Node: Int] = [:]
        var low: [Node: Int] = [:]
        var stack: [Node] = []
        var components: [[Node]] = []
    }
    
    // MARK: - Property
    public let edges: [Node: Set<Node>]
    
    /// The largest sets of nodes that all reach one another, a node alone included. Each is sorted, and so are they.
    public var stronglyConnectedComponents: [[Node]] {
        var walk = Walk()
        for node in edges.keys.sorted() where walk.index[node] == nil {
            visit(node, in: &walk)
        }
        
        return walk.components.sorted { $0.lexicographicallyPrecedes($1) }
    }
    
    // MARK: - Initializer
    public init(edges: [Node: Set<Node>]) {
        self.edges = edges
    }
    
    // MARK: - Public
    // MARK: - Private
    private func visit(_ node: Node, in walk: inout Walk) {
        let index = walk.index.count
        var low = index
        walk.index[node] = index
        walk.low[node] = index
        walk.stack.append(node)
        
        for next in (edges[node] ?? []).sorted() {
            if let known = walk.index[next] {
                if walk.stack.contains(next) {
                    low = min(low, known)
                }
            } else {
                visit(next, in: &walk)
                low = min(low, walk.low[next] ?? low)
            }
        }
        walk.low[node] = low
        
        guard low == index, let start = walk.stack.firstIndex(of: node) else { return }
        
        walk.components.append(walk.stack[start...].sorted())
        walk.stack.removeSubrange(start...)
    }
}
