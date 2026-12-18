import Foundation

// Helper to compare two point sets irrespective of order
func assertEqualSets(_ a: [Point], _ b: [Point], message: String = "") {
    let setA = Set(a)
    let setB = Set(b)
    assert(setA == setB, "Assertion failed: \(message) Expected \(setB) got \(setA)")
}

// Unit Tests --------------------------------------------------------------

func testBasicInsertionAndQuery() {
    let world = Rect(minX: 0, minY: 0, maxX: 100, maxY: 100)
    let tree = SpatialLSMTree(worldRegion: world, memTableCapacity: 4, maxSegmentsBeforeMerge: 3)
    
    let p1 = Point(x: 10, y: 10, id: "tx1")
    let p2 = Point(x: 20, y: 20, id: "tx2")
    let p3 = Point(x: 30, y: 30, id: "tx3")
    let p4 = Point(x: 40, y: 40, id: "tx4")
    let p5 = Point(x: 50, y: 50, id: "tx5")
    
    tree.insert(point: p1)
    tree.insert(point: p2)
    tree.insert(point: p3)
    tree.insert(point: p4) // triggers first flush (capacity 4)
    tree.insert(point: p5) // stays in memTable
    
    // Query a region that includes first three points
    let queryRect1 = Rect(minX: 5, minY: 5, maxX: 35, maxY: 35)
    let result1 = tree.query(in: queryRect1)
    assertEqualSets(result1, [p1, p2, p3], message: "Basic query 1")
    
    // Query a region that includes all points
    let queryRectAll = Rect(minX: 0, minY: 0, maxX: 100, maxY: 100)
    let resultAll = tree.query(in: queryRectAll)
    assertEqualSets(resultAll, [p1, p2, p3, p4, p5], message: "Basic query all")
    
    // Query empty region
    let emptyRect = Rect(minX: 60, minY: 60, maxX: 70, maxY: 70)
    let emptyResult = tree.query(in: emptyRect)
    assert(emptyResult.isEmpty, "Empty region should return no points")
}

func testFlushAndMergeBehavior() {
    let world = Rect(minX: -1000, minY: -1000, maxX: 1000, maxY: 1000)
    // Small capacities to force multiple flushes and a merge
    let tree = SpatialLSMTree(worldRegion: world, memTableCapacity: 2, maxSegmentsBeforeMerge: 2)
    
    // Insert 7 points -> will cause 3 flushes and then a merge
    var points: [Point] = []
    for i in 0..<7 {
        let p = Point(x: Double(i * 10), y: Double(i * 10), id: "tx\(i)")
        points.append(p)
        tree.insert(point: p)
    }
    
    // After all insertions, there should be exactly 1 segment (merged)
    // We cannot access internal segments directly, but we can infer by query correctness.
    let fullRect = Rect(minX: -2000, minY: -2000, maxX: 2000, maxY: 2000)
    let result = tree.query(in: fullRect)
    assertEqualSets(result, points, message: "After merge all points present")
    
    // Ensure that querying a sub‑region still works
    let subRect = Rect(minX: 15, minY: 15, maxX: 55, maxY: 55)
    let expected = points.filter { subRect.contains($0) }
    let subResult = tree.query(in: subRect)
    assertEqualSets(subResult, expected, message: "Sub‑region after merge")
}

func testBoundaryConditions() {
    let world = Rect(minX: 0, minY: 0, maxX: 10, maxY: 10)
    let tree = SpatialLSMTree(worldRegion: world, memTableCapacity: 3, maxSegmentsBeforeMerge: 5)
    
    // Points exactly on the rectangle borders
    let a = Point(x: 0, y: 0, id: "a")
    let b = Point(x: 10, y: 10, id: "b")
    let c = Point(x: 0, y: 10, id: "c")
    let d = Point(x: 10, y: 0, id: "d")
    let inside = Point(x: 5, y: 5, id: "inside")
    
    for p in [a, b, c, d, inside] {
        tree.insert(point: p)
    }
    
    let query = Rect(minX: 0, minY: 0, maxX: 10, maxY: 10)
    let result = tree.query(in: query)
    assertEqualSets(result, [a, b, c, d, inside], message: "Boundary inclusion")
}

// Run all tests
func runAllTests() {
    testBasicInsertionAndQuery()
    testFlushAndMergeBehavior()
    testBoundaryConditions()
    print("All tests passed.")
}

runAllTests()
