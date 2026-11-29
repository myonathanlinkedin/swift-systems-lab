import Foundation

// Helper to compare SCC results irrespective of order
func normalize(_ sccs: [[Int]]) -> [[Int]] {
    return sccs.map { $0.sorted() }.sorted { $0.lexicographicallyPrecedes($1) }
}

func assertEqual(_ lhs: [[Int]], _ rhs: [[Int]], _ message: String) {
    let nlhs = normalize(lhs)
    let nrhs = normalize(rhs)
    assert(nlhs == nrhs, message)
}

// Unit Tests
func testEmptyGraph() {
    var g = Graph(vertexCount: 0)
    var tarjan = TarjanSCC(graph: g)
    let sccs = tarjan.run()
    assertEqual(sccs, [], "Empty graph should yield no SCCs")
}

func testSingleVertex() {
    var g = Graph(vertexCount: 1)
    var tarjan = TarjanSCC(graph: g)
    let sccs = tarjan.run()
    assertEqual(sccs, [[0]], "Single vertex without edges should be its own SCC")
}

func testTwoVerticesOneDirection() {
    var g = Graph(vertexCount: 2, edges: [(0, 1)])
    var tarjan = TarjanSCC(graph: g)
    let sccs = tarjan.run()
    assertEqual(sccs, [[1], [0]], "Two vertices with one directed edge should be separate SCCs")
}

func testSimpleCycle() {
    var g = Graph(vertexCount: 3, edges: [(0,1), (1,2), (2,0)])
    var tarjan = TarjanSCC(graph: g)
    let sccs = tarjan.run()
    assertEqual(sccs, [[0,1,2]], "Three vertices forming a cycle should be one SCC")
}

func testTwoSCCsWithBridge() {
    var g = Graph(vertexCount: 4, edges: [(0,1), (1,0), (2,3), (3,2), (1,2)])
    var tarjan = TarjanSCC(graph: g)
    let sccs = tarjan.run()
    assertEqual(sccs, [[0,1], [2,3]], "Two cycles with a bridge should produce two SCCs")
}

func testSelfLoop() {
    var g = Graph(vertexCount: 1, edges: [(0,0)])
    var tarjan = TarjanSCC(graph: g)
    let sccs = tarjan.run()
    assertEqual(sccs, [[0]], "Self-loop should still be a single SCC")
}

// Run all tests
func runAllTests() {
    testEmptyGraph()
    testSingleVertex()
    testTwoVerticesOneDirection()
    testSimpleCycle()
    testTwoSCCsWithBridge()
    testSelfLoop()
    print("All Tarjan SCC tests passed.")
}

runAllTests()
