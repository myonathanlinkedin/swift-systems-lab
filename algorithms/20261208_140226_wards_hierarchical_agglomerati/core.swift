import Foundation

public struct Point: Equatable, Hashable {
    public var coordinates: [Double]

    public init(_ coordinates: [Double]) {
        self.coordinates = coordinates
    }

    // Euclidean squared distance between two points
    public static func squaredDistance(_ a: Point, _ b: Point) -> Double {
        var sum: Double = 0.0
        for i in 0..<a.coordinates.count {
            let diff = a.coordinates[i] - b.coordinates[i]
            sum += diff * diff
        }
        return sum
    }

    // Weighted combination of two centroids
    public static func combine(centroidA: Point, sizeA: Int,
                               centroidB: Point, sizeB: Int) -> Point {
        let total = Double(sizeA + sizeB)
        var newCoords: [Double] = []
        for i in 0..<centroidA.coordinates.count {
            let weighted = (centroidA.coordinates[i] * Double(sizeA) +
                            centroidB.coordinates[i] * Double(sizeB)) / total
            newCoords.append(weighted)
        }
        return Point(newCoords)
    }
}

public struct Cluster: Equatable {
    public var id: Int                 // unique identifier
    public var indices: [Int]          // indices of original points
    public var centroid: Point
    public var size: Int               // number of points

    public init(id: Int, indices: [Int], centroid: Point, size: Int) {
        self.id = id
        self.indices = indices
        self.centroid = centroid
        self.size = size
    }

    public static func == (lhs: Cluster, rhs: Cluster) -> Bool {
        return lhs.id == rhs.id &&
               lhs.indices == rhs.indices &&
               lhs.centroid == rhs.centroid &&
               lhs.size == rhs.size
    }
}

public struct MergeRecord {
    public var clusterAID: Int
    public var clusterBID: Int
    public var distance: Double
    public var newClusterID: Int

    public init(clusterAID: Int, clusterBID: Int, distance: Double, newClusterID: Int) {
        self.clusterAID = clusterAID
        self.clusterBID = clusterBID
        self.distance = distance
        self.newClusterID = newClusterID
    }
}

public struct WardClustering {
    public let points: [Point]

    // All clusters ever created (including inactive ones)
    public var clusters: [Cluster] = []

    // Active cluster indices (into `clusters` array)
    public var active: [Int] = []

    // Symmetric distance matrix; only upper‑triangular part is used.
    // distances[i][j] where i < j holds the Ward distance; otherwise Double.infinity.
    public var distances: [[Double]] = []

    public var nextClusterID: Int = 0
    public var merges: [MergeRecord] = []

    public init(points: [Point]) {
        self.points = points
        // Initialise singleton clusters
        for i in 0..<points.count {
            let cluster = Cluster(id: i,
                                  indices: [i],
                                  centroid: points[i],
                                  size: 1)
            clusters.append(cluster)
            active.append(i)
        }
        nextClusterID = points.count
        // Initialise distance matrix
        let n = points.count
        distances = Array(repeating: Array(repeating: Double.infinity, count: n), count: n)
        if n > 1 {
            for i in 0..<n {
                for j in i+1..<n {
                    let d = WardClustering.wardDistance(clusterA: clusters[i], clusterB: clusters[j])
                    distances[i][j] = d
                }
            }
        }
    }

    // MARK: - Static helpers

    public static func wardDistance(clusterA: Cluster, clusterB: Cluster) -> Double {
        let sizeA = Double(clusterA.size)
        let sizeB = Double(clusterB.size)
        let centroidDistSq = Point.squaredDistance(clusterA.centroid, clusterB.centroid)
        return (sizeA * sizeB) / (sizeA + sizeB) * centroidDistSq
    }

    // MARK: - Core algorithm

    public mutating func run() -> [MergeRecord] {
        while active.count > 1 {
            // Find the pair with minimal distance
            var minDist = Double.infinity
            var pair: (Int, Int) = (-1, -1)
            for iIdx in 0..<active.count {
                let i = active[iIdx]
                for jIdx in iIdx+1..<active.count {
                    let j = active[jIdx]
                    let d = i < j ? distances[i][j] : distances[j][i]
                    if d < minDist {
                        minDist = d
                        pair = (i, j)
                    }
                }
            }

            let (idxA, idxB) = pair
            let clusterA = clusters[idxA]
            let clusterB = clusters[idxB]

            // Compute new centroid
            let newCentroid = Point.combine(centroidA: clusterA.centroid,
                                            sizeA: clusterA.size,
                                            centroidB: clusterB.centroid,
                                            sizeB: clusterB.size)

            // Create merged cluster
            var newIndices = clusterA.indices
            newIndices.append(contentsOf: clusterB.indices)
            let newCluster = Cluster(id: nextClusterID,
                                     indices: newIndices,
                                     centroid: newCentroid,
                                     size: clusterA.size + clusterB.size)

            clusters.append(newCluster)
            let newIdx = clusters.count - 1

            // Record the merge
            merges.append(MergeRecord(clusterAID: clusterA.id,
                                      clusterBID: clusterB.id,
                                      distance: minDist,
                                      newClusterID: newCluster.id))

            // Update active list
            active.removeAll { $0 == idxA || $0 == idxB }
            active.append(newIdx)

            // Expand distance matrix if needed
            let currentSize = distances.count
            if newIdx >= currentSize {
                // Append a new column to existing rows
                for i in 0..<currentSize {
                    distances[i].append(Double.infinity)
                }
                // Append a new row
                distances.append(Array(repeating: Double.infinity, count: currentSize + 1))
            }

            // Compute distances from the new cluster to all other active clusters
            for otherIdx in active where otherIdx != newIdx {
                let otherCluster = clusters[otherIdx]
                let d = WardClustering.wardDistance(clusterA: newCluster, clusterB: otherCluster)
                if newIdx < otherIdx {
                    distances[newIdx][otherIdx] = d
                } else {
                    distances[otherIdx][newIdx] = d
                }
            }

            // Invalidate distances involving the merged clusters
            for i in 0..<distances.count {
                if i == idxA || i == idxB { continue }
                if idxA < i {
                    distances[idxA][i] = Double.infinity
                } else {
                    distances[i][idxA] = Double.infinity
                }
                if idxB < i {
                    distances[idxB][i] = Double.infinity
                } else {
                    distances[i][idxB] = Double.infinity
                }
            }

            nextClusterID += 1
        }
        return merges
    }
}
