import Foundation

// Helper function to assert equality and print test results.
func assertEqual<T: Equatable>(_ lhs: T, _ rhs: T, _ message: String) {
    if lhs != rhs {
        print("❌ Test failed: \(message). Expected \(rhs), got \(lhs)")
        exit(1)
    } else {
        print("✅ \(message)")
    }
}

// Test 1: Basic flow with known optimal cost.
var graph1 = Graph(n: 4)
graph1.addEdge(0, 1, 2, 1)
graph1.addEdge(0, 2, 1, 2)
graph1.addEdge(1, 3, 1, 3)
graph1.addEdge(2, 3, 2, 1)

var algo1 = MinCostFlow(graph: graph1)
let result1 = algo1.minCostFlow(0, 3, 3)
assertEqual(result1.flow, 3, "Test 1: Flow should be 3")
assertEqual(result1.cost, 10, "Test 1: Cost should be 10")

// Test 2: Bound check – cost exceeds bound.
let bound1 = 9
assertEqual(result1.cost <= bound1, false, "Test 2: Cost exceeds bound")

// Test 3: Bound check – cost within bound.
let bound2 = 10
assertEqual(result1.cost <= bound2, true, "Test 3: Cost within bound")

// Test 4: No path from source to sink.
var graph2 = Graph(n: 3)
graph2.addEdge(0, 1, 1, 5)
// No edge to sink (node 2)
var algo2 = MinCostFlow(graph: graph2)
let result2 = algo2.minCostFlow(0, 2, 1)
assertEqual(result2.flow, 0, "Test 4: No flow possible")
assertEqual(result2.cost, 0, "Test 4: Cost should be 0")

// Test 5: Dynamic update – reduce capacity and recompute.
var graph3 = Graph(n: 4)
graph3.addEdge(0, 1, 2, 1)
graph3.addEdge(0, 2, 1, 2)
graph3.addEdge(1, 3, 1, 3)
graph3.addEdge(2, 3, 2, 1)

// First computation.
var algo3 = MinCostFlow(graph: graph3)
let first = algo3.minCostFlow(0, 3, 3)
assertEqual(first.flow, 3, "Test 5a: Initial flow should be 3")
assertEqual(first.cost, 10, "Test 5a: Initial cost should be 10")

// Update capacity of edge 0->2 to 0 (remove that path).
graph3.adj[0][1].capacity = 0 // Edge 0->2 is at index 1 in adjacency list of node 0.

// Second computation after update.
var algo3b = MinCostFlow(graph: graph3)
let second = algo3b.minCostFlow(0, 3, 3)
assertEqual(second.flow, 1, "Test 5b: Flow after capacity reduction should be 1")
assertEqual(second.cost, 4, "Test 5b: Cost after capacity reduction should be 4")

print("All tests passed successfully.")
