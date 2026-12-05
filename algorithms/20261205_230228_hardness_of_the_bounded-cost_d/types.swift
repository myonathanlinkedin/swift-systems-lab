import Foundation

// Edge represents a directed edge in the flow network.
// The `rev` field stores the index of the reverse edge in the adjacency list of the target vertex.
struct Edge {
    let to: Int
    let rev: Int
    var capacity: Int
    let cost: Int
}

// Graph holds an adjacency list representation of a directed graph.
struct Graph {
    let n: Int
    var adj: [[Edge]]

    init(n: Int) {
        self.n = n
        self.adj = Array(repeating: [], count: n)
    }

    // Adds a directed edge (from -> to) with given capacity and cost.
    // Also adds a reverse edge with zero capacity and negative cost.
    mutating func addEdge(_ from: Int, _ to: Int, _ capacity: Int, _ cost: Int) {
        let forward = Edge(to: to, rev: adj[to].count, capacity: capacity, cost: cost)
        let backward = Edge(to: from, rev: adj[from].count, capacity: 0, cost: -cost)
        adj[from].append(forward)
        adj[to].append(backward)
    }
}

// Simple binary heap priority queue.
// Elements are ordered by the provided comparison closure.
struct PriorityQueue<Element> {
    var heap: [Element] = []
    let areSorted: (Element, Element) -> Bool

    init(sort: @escaping (Element, Element) -> Bool) {
        self.areSorted = sort
    }

    var isEmpty: Bool { heap.isEmpty }

    mutating func push(_ element: Element) {
        heap.append(element)
        siftUp(heap.count - 1)
    }

    mutating func pop() -> Element? {
        guard !heap.isEmpty else { return nil }
        if heap.count == 1 { return heap.removeLast() }
        let value = heap[0]
        heap[0] = heap.removeLast()
        siftDown(0)
        return value
    }

    private mutating func siftUp(_ index: Int) {
        var child = index
        var parent = (child - 1) / 2
        while child > 0 && areSorted(heap[child], heap[parent]) {
            heap.swapAt(child, parent)
            child = parent
            parent = (child - 1) / 2
        }
    }

    private mutating func siftDown(_ index: Int) {
        var parent = index
        while true {
            let left = parent * 2 + 1
            let right = left + 1
            var candidate = parent
            if left < heap.count && areSorted(heap[left], heap[candidate]) {
                candidate = left
            }
            if right < heap.count && areSorted(heap[right], heap[candidate]) {
                candidate = right
            }
            if candidate == parent { break }
            heap.swapAt(parent, candidate)
            parent = candidate
        }
    }
}
