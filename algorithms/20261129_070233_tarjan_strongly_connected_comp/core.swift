import Foundation

public struct Graph {
    public var adjacency: [[Int]]
    
    public init(vertexCount: Int, edges: [(Int, Int)] = []) {
        self.adjacency = Array(repeating: [], count: vertexCount)
        for (src, dst) in edges {
            addEdge(from: src, to: dst)
        }
    }
    
    public var vertexCount: Int {
        adjacency.count
    }
    
    public mutating func addEdge(from src: Int, to dst: Int) {
        guard src >= 0 && src < vertexCount && dst >= 0 && dst < vertexCount else {
            return
        }
        adjacency[src].append(dst)
    }
}

public struct TarjanSCC {
    var graph: Graph
    var index: Int = 0
    var indices: [Int]
    var lowlink: [Int]
    var onStack: [Bool]
    var stack: [Int] = []
    
    public init(graph: Graph) {
        self.graph = graph
        let n = graph.vertexCount
        self.indices = Array(repeating: -1, count: n)
        self.lowlink = Array(repeating: 0, count: n)
        self.onStack = Array(repeating: false, count: n)
    }
    
    public mutating func run() -> [[Int]] {
        var result: [[Int]] = []
        for v in 0..<graph.vertexCount {
            if indices[v] == -1 {
                strongConnect(v, &result)
            }
        }
        return result
    }
    
    private mutating func strongConnect(_ v: Int, _ result: inout [[Int]]) {
        indices[v] = index
        lowlink[v] = index
        index += 1
        stack.append(v)
        onStack[v] = true
        
        for w in graph.adjacency[v] {
            if indices[w] == -1 {
                strongConnect(w, &result)
                lowlink[v] = min(lowlink[v], lowlink[w])
            } else if onStack[w] {
                lowlink[v] = min(lowlink[v], indices[w])
            }
        }
        
        if lowlink[v] == indices[v] {
            var component: [Int] = []
            while true {
                let w = stack.removeLast()
                onStack[w] = false
                component.append(w)
                if w == v { break }
            }
            result.append(component)
        }
    }
}
