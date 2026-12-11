import Foundation

public struct Vector: Equatable {
    public var components: [Double]

    public init(_ components: [Double]) {
        self.components = components
    }
}

public struct Neighbor: Comparable, Equatable {
    public var index: Int          // Index of the vector in the database
    public var distance: Double    // Smaller distance means closer

    public init(index: Int, distance: Double) {
        self.index = index
        self.distance = distance
    }

    // Comparable: order by distance (ascending)
    public static func < (lhs: Neighbor, rhs: Neighbor) -> Bool {
        return lhs.distance < rhs.distance
    }

    // Equatable: both index and distance must match
    public static func == (lhs: Neighbor, rhs: Neighbor) -> Bool {
        return lhs.index == rhs.index && lhs.distance == rhs.distance
    }
}

public struct SearchResult {
    public var queryIndex: Int
    public var neighbors: [Neighbor]   // Sorted by distance ascending

    public init(queryIndex: Int, neighbors: [Neighbor]) {
        self.queryIndex = queryIndex
        self.neighbors = neighbors
    }
}

public struct EvaluationMetrics {
    public var averageRecall: Double
    public var perQueryRecall: [Double]

    public init(averageRecall: Double, perQueryRecall: [Double]) {
        self.averageRecall = averageRecall
        self.perQueryRecall = perQueryRecall
    }
}
