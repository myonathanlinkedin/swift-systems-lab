import Foundation

public struct Point: Comparable, Hashable {
    public var coordinates: [Double]

    public init(_ coordinates: [Double]) {
        self.coordinates = coordinates
    }

    // Euclidean distance squared (avoids sqrt for comparison)
    public func distanceSquared(to other: Point) -> Double {
        precondition(self.coordinates.count == other.coordinates.count,
                     "Dimensionality mismatch")
        var sum: Double = 0.0
        for i in 0..<coordinates.count {
            let diff = self.coordinates[i] - other.coordinates[i]
            sum += diff * diff
        }
        return sum
    }

    // MARK: Comparable
    public static func < (lhs: Point, rhs: Point) -> Bool {
        // Lexicographic order
        let minCount = min(lhs.coordinates.count, rhs.coordinates.count)
        for i in 0..<minCount {
            if lhs.coordinates[i] < rhs.coordinates[i] {
                return true
            } else if lhs.coordinates[i] > rhs.coordinates[i] {
                return false
            }
        }
        return lhs.coordinates.count < rhs.coordinates.count
    }

    public static func == (lhs: Point, rhs: Point) -> Bool {
        return lhs.coordinates == rhs.coordinates
    }

    // MARK: Hashable
    public func hash(into hasher: inout Hasher) {
        for v in coordinates {
            hasher.combine(v)
        }
    }
}

// Graph node storing a point and adjacency list (indices into PDGIndex.nodes)
public struct GraphNode {
    public var id: Int               // stable identifier
    public var point: Point
    public var neighbors: [Int]      // neighbor node ids

    public init(id: Int, point: Point, neighbors: [Int] = []) {
        self.id = id
        self.point = point
        self.neighbors = neighbors
    }
}

// MARK: Helper for sorting distances
public struct DistanceRecord {
    public var nodeId: Int
    public var distanceSq: Double

    public init(nodeId: Int, distanceSq: Double) {
        self.nodeId = nodeId
        self.distanceSq = distanceSq
    }
}
