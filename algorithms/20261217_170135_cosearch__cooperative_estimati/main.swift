import Foundation

// Helper to compute brute-force nearest neighbors for verification.
func bruteForceSearch(graph: Graph, query: Vector, k: Int) -> [SearchResult] {
    var all: [SearchResult] = []
    for node in graph.nodes.values {
        let dist = query.squaredDistance(to: node.vector)
        all.append(SearchResult(nodeId: node.id, distance: dist))
    }
    all.sort { $0.distance < $1.distance }
    return Array(all.prefix(k))
}

// Build a tiny synthetic graph.
// Nodes are placed on a 2D grid; edges connect to immediate Manhattan neighbors.
// Memory nodes are the first half of IDs; the rest are SSD.
var graph = Graph()
let gridSize = 3
var nodeId = 0
for x in 0..<gridSize {
    for y in 0..<gridSize {
        let vec = Vector([Float(x), Float(y)])
        graph.addNode(Node(id: nodeId, vector: vec))
        nodeId += 1
    }
}

// Populate neighbor lists.
for node in graph.nodes.values {
    var memNeighbors: [Int] = []
    var ssdNeighbors: [Int] = []
    let x = Int(node.vector.components[0])
    let y = Int(node.vector.components[1])
    let deltas = [(-1,0),(1,0),(0,-1),(0,1)]
    for (dx, dy) in deltas {
        let nx = x + dx
        let ny = y + dy
        if nx >= 0 && nx < gridSize && ny >= 0 && ny < gridSize {
            let neighborId = nx * gridSize + ny
            // Simple split: even IDs -> memory, odd IDs -> SSD
            if neighborId % 2 == 0 {
                memNeighbors.append(neighborId)
            } else {
                ssdNeighbors.append(neighborId)
            }
        }
    }
    // Update node in graph (struct is value type, need to replace)
    var mutableNode = node
    mutableNode.neighborsMemory = memNeighbors
    mutableNode.neighborsSSD = ssdNeighbors
    graph.nodes[node.id] = mutableNode
}

// Define memory node set (even IDs).
let memoryIds = Set(graph.nodes.keys.filter { $0 % 2 == 0 })

// Instantiate engine.
var engine = CoSearchEngine(graph: graph, memoryNodeIds: memoryIds)

// Test cases.
func testSearch(query: Vector, k: Int) {
    let coResults = engine.search(query: query, k: k)
    let bruteResults = bruteForceSearch(graph: graph, query: query, k: k)

    // Verify same node IDs and distances (within tiny epsilon).
    assert(coResults.count == bruteResults.count, "Result count mismatch")
    for (co, bf) in zip(coResults, bruteResults) {
        assert(co.nodeId == bf.nodeId, "Node ID mismatch: \(co.nodeId) vs \(bf.nodeId)")
        let diff = abs(co.distance - bf.distance)
        assert(diff < 1e-4, "Distance mismatch: \(co.distance) vs \(bf.distance)")
    }
}

// Edge case: query exactly at a node.
testSearch(query: Vector([1.0, 1.0]), k: 3)

// Edge case: query between nodes.
testSearch(query: Vector([0.5, 0.5]), k: 4)

// Edge case: k larger than number of nodes.
testSearch(query: Vector([2.0, 2.0]), k: 20)

// Edge case: empty graph.
var emptyGraph = Graph()
var emptyEngine = CoSearchEngine(graph: emptyGraph, memoryNodeIds: [])
let emptyResult = emptyEngine.search(query: Vector([0.0, 0.0]), k: 5)
assert(emptyResult.isEmpty, "Expected empty result for empty graph")

print("All CoSearch unit tests passed.")
