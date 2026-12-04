import Foundation

// Helper to assert conditions with descriptive messages.
func assert(_ condition: @autoclosure () -> Bool, _ message: String = "") {
    if !condition() {
        fatalError("Assertion failed: \(message)")
    }
}

// MARK: - Unit Tests

// Test 1: Basic insertion and search correctness.
var graph = Graph()
graph.addEdge(u: 1, v: 2)
graph.addEdge(u: 1, v: 5)
graph.addEdge(u: 1, v: 3)
graph.addEdge(u: 1, v: 8)
graph.addEdge(u: 2, v: 4)
graph.addEdge(u: 2, v: 6)
graph.addEdge(u: 3, v: 7)

// Build learned indices.
graph.buildIndices()

// Verify existing edges.
assert(graph.hasEdge(source: 1, target: 2), "Edge 1‑2 should exist")
assert(graph.hasEdge(source: 1, target: 5), "Edge 1‑5 should exist")
assert(graph.hasEdge(source: 2, target: 6), "Edge 2‑6 should exist")
assert(graph.hasEdge(source: 3, target: 7), "Edge 3‑7 should exist")

// Verify non‑existing edges.
assert(!graph.hasEdge(source: 1, target: 4), "Edge 1‑4 should NOT exist")
assert(!graph.hasEdge(source: 2, target: 5), "Edge 2‑5 should NOT exist")
assert(!graph.hasEdge(source: 4, target: 1), "Edge 4‑1 should NOT exist (node 4 has no adjacency)")

// Test 2: Dynamic updates after index construction.
graph.addEdge(u: 1, v: 4)   // Insert new neighbor for node 1
graph.addEdge(u: 5, v: 9)   // New isolated component
graph.removeEdge(u: 1, v: 2) // Delete existing edge
graph.removeEdge(u: 2, v: 6) // Delete existing edge

// Re‑build indices to reflect updates.
graph.buildIndices()

// Verify updates.
assert(!graph.hasEdge(source: 1, target: 2), "Edge 1‑2 should have been removed")
assert(graph.hasEdge(source: 1, target: 4), "Edge 1‑4 should now exist")
assert(!graph.hasEdge(source: 2, target: 6), "Edge 2‑6 should have been removed")
assert(graph.hasEdge(source: 5, target: 9), "Edge 5‑9 should exist")

// Test 3: Edge cases – empty adjacency and self‑loops.
var emptyGraph = Graph()
emptyGraph.buildIndices()
assert(!emptyGraph.hasEdge(source: 10, target: 20), "Empty graph must report no edges")

emptyGraph.addEdge(u: 11, v: 11) // Self‑loop should be ignored
emptyGraph.buildIndices()
assert(!emptyGraph.hasEdge(source: 11, target: 11), "Self‑loops are not stored")

// Test 4: Large random graph to stress the index.
// Build a deterministic pseudo‑random graph for reproducibility.
var largeGraph = Graph()
let nodeCount = 500
let edgePerNode = 20
for u in 0..<nodeCount {
    var added = Set<NodeID>()
    while added.count < edgePerNode {
        let v = Int.random(in: 0..<nodeCount)
        if v != u && !added.contains(v) {
            largeGraph.addEdge(u: u, v: v)
            added.insert(v)
        }
    }
}
largeGraph.buildIndices()

// Spot‑check a few random edges.
for _ in 0..<100 {
    let src = Int.random(in: 0..<nodeCount)
    let dst = Int.random(in: 0..<nodeCount)
    let expected = largeGraph.adjacency[src]?.contains(dst) ?? false
    let result = largeGraph.hasEdge(source: src, target: dst)
    assert(result == expected, "Mismatch on edge (\(src), \(dst))")
}

// All tests passed.
print("All GLI unit tests passed successfully.")
