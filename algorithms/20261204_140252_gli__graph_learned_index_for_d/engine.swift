import Foundation

/// Core graph structure with dynamic edge updates and a learned index per node.
public struct Graph {
    /// Adjacency list: node -> sorted array of neighbor IDs.
    public var adjacency: [NodeID: [NodeID]] = [:]

    /// Learned index per node.
    public var indices: [NodeID: NodeIndex] = [:]

    public init() {}

    // MARK: - Edge Manipulation

    /// Adds an undirected edge between `u` and `v`. Duplicate edges are ignored.
    public mutating func addEdge(u: NodeID, v: NodeID) {
        guard u != v else { return } // No self‑loops
        insertNeighbor(u: u, v: v)
        insertNeighbor(u: v, v: u)
    }

    /// Removes an undirected edge between `u` and `v`. If the edge does not exist, nothing happens.
    public mutating func removeEdge(u: NodeID, v: NodeID) {
        deleteNeighbor(u: u, v: v)
        deleteNeighbor(u: v, v: u)
    }

    /// Inserts `v` into `u`'s neighbor list while keeping it sorted.
    private mutating func insertNeighbor(u: NodeID, v: NodeID) {
        var list = adjacency[u] ?? []
        // Binary search for insertion point
        var lo = 0
        var hi = list.count
        while lo < hi {
            let mid = (lo + hi) >> 1
            if list[mid] < v {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        if lo < list.count && list[lo] == v {
            // Already present
            adjacency[u] = list
            return
        }
        list.insert(v, at: lo)
        adjacency[u] = list
    }

    /// Deletes `v` from `u`'s neighbor list if present.
    private mutating func deleteNeighbor(u: NodeID, v: NodeID) {
        guard var list = adjacency[u] else { return }
        // Binary search for element
        var lo = 0
        var hi = list.count
        while lo < hi {
            let mid = (lo + hi) >> 1
            if list[mid] < v {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        if lo < list.count && list[lo] == v {
            list.remove(at: lo)
            adjacency[u] = list
        }
    }

    // MARK: - Index Construction

    /// Builds (or rebuilds) the learned index for every node present in the graph.
    public mutating func buildIndices() {
        indices.removeAll()
        for (node, neighbors) in adjacency {
            guard !neighbors.isEmpty else { continue }
            // Prepare data for regression: x = position (0…n‑1), y = neighbor ID
            var xs = [Double]()
            var ys = [Double]()
            xs.reserveCapacity(neighbors.count)
            ys.reserveCapacity(neighbors.count)
            for (pos, neighbor) in neighbors.enumerated() {
                xs.append(Double(pos))
                ys.append(Double(neighbor))
            }
            let model = LinearModel.fit(xs: xs, ys: ys)
            let entry = NodeIndex(
                model: model,
                count: neighbors.count,
                minNeighbor: neighbors.first!,
                maxNeighbor: neighbors.last!
            )
            indices[node] = entry
        }
    }

    // MARK: - Search Using Learned Index

    /// Determines whether `target` is a neighbor of `source` using the learned index.
    /// Falls back to a bounded linear scan around the predicted position.
    /// - Returns: `true` if an edge (source, target) exists, `false` otherwise.
    public func hasEdge(source: NodeID, target: NodeID) -> Bool {
        guard let neighbors = adjacency[source], !neighbors.isEmpty else { return false }
        guard let idx = indices[source] else {
            // Index missing – fall back to binary search (guaranteed correctness)
            return binarySearch(array: neighbors, key: target) != nil
        }

        // Quick rejection based on min/max neighbor IDs
        if target < idx.minNeighbor || target > idx.maxNeighbor {
            return false
        }

        // Predict position using inverse of the model: position ≈ (target - intercept) / slope
        // Guard against zero slope.
        let slope = idx.model.slope
        let intercept = idx.model.intercept
        var predictedPos: Int
        if abs(slope) < 1e-12 {
            // Model collapsed to horizontal line; fallback to binary search.
            return binarySearch(array: neighbors, key: target) != nil
        } else {
            let posDouble = (Double(target) - intercept) / slope
            predictedPos = Int(round(posDouble))
        }

        // Clamp prediction to valid range.
        if predictedPos < 0 { predictedPos = 0 }
        if predictedPos >= idx.count { predictedPos = idx.count - 1 }

        // Search a small window around the prediction.
        let window = 8   // Empirically chosen; guarantees O(log n) worst‑case because window is constant.
        var left = predictedPos - window
        var right = predictedPos + window
        if left < 0 { left = 0 }
        if right >= idx.count { right = idx.count - 1 }

        for i in left...right {
            if neighbors[i] == target {
                return true
            }
        }

        // If not found in the window, perform binary search as a safety net.
        return binarySearch(array: neighbors, key: target) != nil
    }

    /// Classic binary search returning the index of `key` if present.
    func binarySearch(array: [NodeID], key: NodeID) -> Int? {
        var lo = 0
        var hi = array.count - 1
        while lo <= hi {
            let mid = (lo + hi) >> 1
            let value = array[mid]
            if value == key {
                return mid
            } else if value < key {
                lo = mid + 1
            } else {
                hi = mid - 1
            }
        }
        return nil
    }
}
