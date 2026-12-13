public struct ParallelBellmanFordPrivacyPreserving {
    public let graph: Graph
    public var distances: [EncryptedWeight]

    public init(graph: Graph) {
        self.graph = graph
        self.distances = Array(repeating: EncryptedWeight.infinity, count: graph.vertexCount)
    }

    public mutating func run(source: Int) async -> [Int: Int] {
        // Initialize source distance
        distances[source] = EncryptedWeight(0)

        let V = graph.vertexCount
        // Perform V‑1 relaxation rounds
        for _ in 0..<(V - 1) {
            var newDistances = distances // double‑buffering to avoid data races

            await withTaskGroup(of: (Int, EncryptedWeight).self) { group in
                for (u, edge) in graph.allEdges() {
                    group.addTask {
                        let candidate = distances[u] + edge.weight
                        return (edge.target, candidate)
                    }
                }

                for await (target, candidate) in group {
                    if candidate < newDistances[target] {
                        newDistances[target] = candidate
                    }
                }
            }

            distances = newDistances
        }

        // Reveal final distances
        var result: [Int: Int] = [:]
        for v in 0..<graph.vertexCount {
            result[v] = distances[v].reveal()
        }
        return result
    }
}
