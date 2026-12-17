import Foundation

public struct CoSearchEngine {
    public var graph: Graph
    // IDs that are considered "in-memory". All others are treated as SSD.
    public var memoryNodeIds: Set<Int>

    public init(graph: Graph, memoryNodeIds: Set<Int>) {
        self.graph = graph
        self.memoryNodeIds = memoryNodeIds
    }

    // Cooperative search returning the k nearest nodes to the query vector.
    public mutating func search(query: Vector, k: Int) -> [SearchResult] {
        precondition(k > 0, "k must be positive")
        guard let entryId = graph.allNodeIds.first else {
            return []
        }

        var visited = Set<Int>()
        var resultHeap = MinHeap<PQItem>()          // Max-heap behavior simulated by storing negative distances
        var candidateHeap = MinHeap<PQItem>()       // Min-heap of frontier nodes

        // Helper to push a candidate if not visited.
        func consider(nodeId: Int) {
            guard !visited.contains(nodeId), let node = graph.node(withId: nodeId) else { return }
            visited.insert(nodeId)
            let dist = query.squaredDistance(to: node.vector)
            candidateHeap.push(PQItem(nodeId: nodeId, distance: dist))
        }

        // Initialize with entry point.
        consider(nodeId: entryId)

        while !candidateHeap.isEmpty && resultHeap.count < k {
            guard let current = candidateHeap.pop() else { break }
            // Insert into result heap (as max-heap by using negative distance)
            resultHeap.push(PQItem(nodeId: current.nodeId, distance: -current.distance))

            // Expand neighbors, respecting memory/SSD split.
            guard let currentNode = graph.node(withId: current.nodeId) else { continue }

            // Memory neighbors are expanded immediately.
            for nbId in currentNode.neighborsMemory {
                consider(nodeId: nbId)
            }

            // SSD neighbors are expanded only after we have collected at least one result from memory.
            // This simple policy mimics cooperative estimation.
            if resultHeap.count >= 1 {
                for nbId in currentNode.neighborsSSD {
                    consider(nodeId: nbId)
                }
            }
        }

        // Extract top-k results, converting back to positive distances and sorting.
        var results: [SearchResult] = []
        while let item = resultHeap.pop() {
            results.append(SearchResult(nodeId: item.nodeId, distance: -item.distance))
        }
        // Sort ascending by distance.
        results.sort { $0.distance < $1.distance }
        // Trim to k (in case we collected more due to heap mechanics).
        if results.count > k {
            results = Array(results.prefix(k))
        }
        return results
    }
}
