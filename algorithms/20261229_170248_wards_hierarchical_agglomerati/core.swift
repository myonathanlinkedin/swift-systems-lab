import Foundation

/// Represents a point in Euclidean space.
public struct Point: Equatable, Hashable {
    public let coordinates: [Double]

    public init(_ coordinates: [Double]) {
        self.coordinates = coordinates
    }

    /// Squared Euclidean distance between two points.
    public static func squaredDistance(_ a: Point, _ b: Point) -> Double {
        precondition(a.coordinates.count == b.coordinates.count,
                     "Points must have the same dimensionality")
        var sum: Double = 0.0
        for i in 0..<a.coordinates.count {
            let diff = a.coordinates[i] - b.coordinates[i]
            sum += diff * diff
        }
        return sum
    }
}

/// A mutable cluster of points with a cached centroid.
public struct Cluster {
    public var points: [Point]
    public var centroid: [Double]

    public var size: Int { points.count }

    public init(points: [Point]) {
        precondition(!points.isEmpty, "Cluster must contain at least one point")
        self.points = points
        self.centroid = Cluster.computeCentroid(of: points)
    }

    /// Recomputes the centroid from the current points.
    public mutating func recomputeCentroid() {
        self.centroid = Cluster.computeCentroid(of: points)
    }

    /// Computes the centroid of a set of points.
    private static func computeCentroid(of pts: [Point]) -> [Double] {
        let dim = pts[0].coordinates.count
        var sum = Array(repeating: 0.0, count: dim)
        for p in pts {
            for i in 0..<dim {
                sum[i] += p.coordinates[i]
            }
        }
        return sum.map { $0 / Double(pts.count) }
    }
}

/// Implements Ward's Hierarchical Agglomerative Clustering.
public struct WardClustering {
    var points: [Point]

    public init(points: [Point]) {
        precondition(!points.isEmpty, "Input point set must be non‑empty")
        // Ensure all points share dimensionality.
        let dim = points[0].coordinates.count
        for p in points {
            precondition(p.coordinates.count == dim,
                         "All points must have the same dimensionality")
        }
        self.points = points
    }

    /// Executes the clustering until exactly `targetClusterCount` clusters remain.
    /// - Parameter targetClusterCount: Desired number of clusters (≥1 and ≤ points.count).
    /// - Returns: An array of clusters, each represented as an array of `Point`.
    public mutating func run(targetClusterCount k: Int) -> [[Point]] {
        precondition(k >= 1 && k <= points.count,
                     "Target cluster count must be between 1 and the number of points")
        // Initialise each point as its own cluster.
        var clusters = points.map { Cluster(points: [$0]) }

        while clusters.count > k {
            // Find the pair (i, j) with minimal Ward increase.
            var bestI = 0
            var bestJ = 1
            var bestDelta = WardClustering.wardIncrease(between: clusters[0], and: clusters[1])

            for i in 0..<(clusters.count - 1) {
                for j in (i + 1)..<clusters.count {
                    let delta = WardClustering.wardIncrease(between: clusters[i], and: clusters[j])
                    if delta < bestDelta - 1e-12 { // tolerance for floating‑point noise
                        bestDelta = delta
                        bestI = i
                        bestJ = j
                    }
                }
            }

            // Merge clusters[bestI] and clusters[bestJ] into a new cluster.
            var mergedPoints = clusters[bestI].points
            mergedPoints.append(contentsOf: clusters[bestJ].points)
            let newCluster = Cluster(points: mergedPoints)

            // Remove the two old clusters (higher index first to keep indices valid).
            if bestI > bestJ {
                clusters.remove(at: bestI)
                clusters.remove(at: bestJ)
            } else {
                clusters.remove(at: bestJ)
                clusters.remove(at: bestI)
            }
            clusters.append(newCluster)
        }

        // Return plain point arrays.
        return clusters.map { $0.points }
    }

    /// Computes the increase in within‑cluster sum of squares when merging two clusters.
    private static func wardIncrease(between a: Cluster, and b: Cluster) -> Double {
        // Δ = (|A| * |B|) / (|A| + |B|) * ||c_A - c_B||²
        let sizeA = Double(a.size)
        let sizeB = Double(b.size)
        var sqDist: Double = 0.0
        for i in 0..<a.centroid.count {
            let diff = a.centroid[i] - b.centroid[i]
            sqDist += diff * diff
        }
        return (sizeA * sizeB) / (sizeA + sizeB) * sqDist
    }
}
