import Foundation

public struct PDGIndex {
    public var nodes: [GraphNode]          // all nodes indexed by id (position in array)

    // Build the index by connecting each node to its k nearest neighbors (excluding itself)
    public init(points: [Point], k: Int) {
        precondition(k >= 0, "k must be non‑negative")
        var tempNodes: [GraphNode] = []
        for (idx, pt) in points.enumerated() {
            tempNodes.append(GraphNode(id: idx, point: pt))
        }
        self.nodes = tempNodes
        // Populate neighbor lists
        if k > 0 && !points.isEmpty {
            for i in 0..<nodes.count {
                var records: [DistanceRecord] = []
                let pi = nodes[i].point
                for j in 0..<nodes.count where i != j {
                    let distSq = pi.distanceSquared(to: nodes[j].point)
                    records.append(DistanceRecord(nodeId: j, distanceSq: distSq))
                }
                records.sort { $0.distanceSq < $1.distanceSq }
                let neighborCount = min(k, records.count)
                let neighborIds = records.prefix(neighborCount).map { $0.nodeId }
                nodes[i].neighbors = neighborIds
            }
        }
    }

    // Reverse k‑Nearest Neighbor query.
    // Returns the ids of all data points p such that the query point q is among the k nearest neighbors of p.
    public func reverseKNN(query: Point, k: Int) -> [Int] {
        precondition(k >= 0, "k must be non‑negative")
        guard !nodes.isEmpty else { return [] }
        var result: [Int] = []

        // Pre‑compute distance from query to every node (O(n))
        var queryDistSq: [Int: Double] = [:]
        for node in nodes {
            queryDistSq[node.id] = node.point.distanceSquared(to: query)
        }

        // For each node, determine its k‑nearest neighbor distance threshold.
        // We can reuse the neighbor list if it already contains the true k‑nearest neighbors.
        // However, because the neighbor list is built with the same k, it is sufficient.
        // Edge case: if k >= nodes.count, every node qualifies.
        if k >= nodes.count {
            return nodes.map { $0.id }
        }

        for node in nodes {
            // Gather distances to all other nodes (including query) to find kth distance.
            // Use neighbor list as candidate set; if neighbor list size < k, we need to examine all.
            var candidateRecords: [DistanceRecord] = []

            // Add pre‑computed neighbor distances
            for neighborId in node.neighbors {
                let distSq = node.point.distanceSquared(to: nodes[neighborId].point)
                candidateRecords.append(DistanceRecord(nodeId: neighborId, distanceSq: distSq))
            }

            // If neighbor list is insufficient, fall back to full scan
            if candidateRecords.count < k {
                candidateRecords.removeAll()
                for other in nodes where other.id != node.id {
                    let distSq = node.point.distanceSquared(to: other.point)
                    candidateRecords.append(DistanceRecord(nodeId: other.id, distanceSq: distSq))
                }
            }

            candidateRecords.sort { $0.distanceSq < $1.distanceSq }
            let kthDistSq = candidateRecords[min(k - 1, candidateRecords.count - 1)].distanceSq

            // If query distance is <= kthDistSq, node qualifies
            if let qDist = queryDistSq[node.id], qDist <= kthDistSq {
                result.append(node.id)
            }
        }
        return result
    }
}

// Brute‑force reference implementation for verification
public func bruteForceReverseKNN(points: [Point], query: Point, k: Int) -> [Int] {
    guard !points.isEmpty else { return [] }
    var result: [Int] = []
    let n = points.count
    for i in 0..<n {
        var distances: [Double] = []
        for j in 0..<n where i != j {
            distances.append(points[i].distanceSquared(to: points[j]))
        }
        distances.sort()
        let kthDist = (k <= distances.count) ? distances[k - 1] : distances.last!
        let queryDist = points[i].distanceSquared(to: query)
        if queryDist <= kthDist {
            result.append(i)
        }
    }
    return result
}
