import Foundation

public struct Vector: Equatable {
    public var components: [Float]

    public init(_ components: [Float]) {
        self.components = components
    }

    // Euclidean squared distance
    public func squaredDistance(to other: Vector) -> Float {
        precondition(self.components.count == other.components.count, "Dimension mismatch")
        var sum: Float = 0.0
        for i in 0..<components.count {
            let diff = self.components[i] - other.components[i]
            sum += diff * diff
        }
        return sum
    }

    public static func == (lhs: Vector, rhs: Vector) -> Bool {
        return lhs.components == rhs.components
    }
}

// Node in the graph. Neighbors are split into memory and SSD groups.
public struct Node {
    public let id: Int
    public let vector: Vector
    public var neighborsMemory: [Int]   // IDs of neighbors stored in memory
    public var neighborsSSD: [Int]      // IDs of neighbors stored on SSD

    public init(id: Int, vector: Vector, neighborsMemory: [Int] = [], neighborsSSD: [Int] = []) {
        self.id = id
        self.vector = vector
        self.neighborsMemory = neighborsMemory
        self.neighborsSSD = neighborsSSD
    }
}

// Whole graph container.
public final class Graph {
    // All nodes indexed by id.
    public var nodes: [Int: Node] = [:]

    public init() {}

    public func addNode(_ node: Node) {
        nodes[node.id] = node
    }

    public func node(withId id: Int) -> Node? {
        return nodes[id]
    }

    public var allNodeIds: [Int] {
        return Array(nodes.keys)
    }
}

// Result of a search.
public struct SearchResult {
    public let nodeId: Int
    public let distance: Float
}

// Priority queue item.
public struct PQItem: Comparable {
    public let nodeId: Int
    public let distance: Float

    public static func < (lhs: PQItem, rhs: PQItem) -> Bool {
        return lhs.distance < rhs.distance
    }

    public static func == (lhs: PQItem, rhs: PQItem) -> Bool {
        return lhs.nodeId == rhs.nodeId && lhs.distance == rhs.distance
    }
}

// Simple binary min-heap priority queue.
public struct MinHeap<T: Comparable> {
    var elements: [T] = []

    public init() {}

    public var isEmpty: Bool {
        return elements.isEmpty
    }

    public var count: Int {
        return elements.count
    }

    public mutating func push(_ value: T) {
        elements.append(value)
        siftUp(from: elements.count - 1)
    }

    public mutating func pop() -> T? {
        guard !elements.isEmpty else { return nil }
        if elements.count == 1 {
            return elements.removeLast()
        } else {
            let value = elements[0]
            elements[0] = elements.removeLast()
            siftDown(from: 0)
            return value
        }
    }

    private mutating func siftUp(from index: Int) {
        var child = index
        var parent = (child - 1) / 2
        while child > 0 && elements[child] < elements[parent] {
            elements.swapAt(child, parent)
            child = parent
            parent = (child - 1) / 2
        }
    }

    private mutating func siftDown(from index: Int) {
        var parent = index
        while true {
            let left = 2 * parent + 1
            let right = left + 1
            var candidate = parent

            if left < elements.count && elements[left] < elements[candidate] {
                candidate = left
            }
            if right < elements.count && elements[right] < elements[candidate] {
                candidate = right
            }
            if candidate == parent { return }
            elements.swapAt(parent, candidate)
            parent = candidate
        }
    }
}
