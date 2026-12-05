import Foundation

// Helper to generate deterministic pseudo‑random points
func generatePoints(count: Int, seed: UInt64 = 0xDEADBEEF) -> [Point] {
    var rng = SeededGenerator(seed: seed)
    var points: [Point] = []
    for i in 0..<count {
        let x = Double.random(in: -1000.0...1000.0, using: &rng)
        let y = Double.random(in: -1000.0...1000.0, using: &rng)
        points.append(Point(x: x, y: y, id: i))
    }
    return points
}

// Simple deterministic random number generator (Linear Congruential Generator)
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    
    init(seed: UInt64) {
        self.state = seed
    }
    
    mutating func next() -> UInt64 {
        // Constants from Numerical Recipes
        state = 2862933555777941757 &* state &+ 3037000493
        return state
    }
}

// Unit Tests
func runTests() {
    // Define world bounds
    let world = Rect(minX: -1000.0, maxX: 1000.0, minY: -1000.0, maxY: 1000.0)
    
    // Test 1: Basic insertion and query on a single Quadtree
    var qt = Quadtree(bounds: world, nodeCapacity: 4)
    let p1 = Point(x: 0.0, y: 0.0, id: 1)
    let p2 = Point(x: -500.0, y: 500.0, id: 2)
    let p3 = Point(x: 999.9, y: -999.9, id: 3)
    qt.insert(p1)
    qt.insert(p2)
    qt.insert(p3)
    assert(qt.pointCount() == 3, "Quadtree should contain 3 points")
    let queryAll = qt.query(in: world)
    assert(Set(queryAll.map { $0.id }) == Set([1,2,3]), "Query all should return all inserted points")
    
    // Test 2: Range query correctness
    let smallRect = Rect(minX: -600.0, maxX: 10.0, minY: -10.0, maxY: 600.0)
    let rangeResult = qt.query(in: smallRect)
    let expectedIDs = Set([1,2])
    assert(Set(rangeResult.map { $0.id }) == expectedIDs, "Range query returned unexpected points")
    
    // Test 3: LSMTree insertion, automatic flushing, and query
    let lsm = LSMTree(bounds: world, nodeCapacity: 4, flushThreshold: 8)
    let points = generatePoints(count: 25)
    for p in points {
        lsm.insert(p)
    }
    // After 25 inserts with threshold 8, we expect at most 3 levels (8,8,8) plus remainder in memTable
    let totalLevels = lsm.levels.compactMap { $0 }.count
    assert(totalLevels <= 4, "LSM should not exceed expected number of levels")
    assert(lsm.totalPointCount() == 25, "LSM total point count mismatch")
    
    // Verify that a random rectangular query matches brute‑force result
    let queryRect = Rect(minX: -200.0, maxX: 200.0, minY: -200.0, maxY: 200.0)
    let lsmResult = lsm.query(in: queryRect)
    let bruteForce = points.filter { queryRect.contains($0) }
    assert(Set(lsmResult.map { $0.id }) == Set(bruteForce.map { $0.id }), "LSM range query mismatch with brute force")
    
    // Test 4: Edge case – point exactly on boundary
    let boundaryPoint = Point(x: -1000.0, y: 1000.0, id: 9999)
    lsm.insert(boundaryPoint)
    let boundaryQuery = lsm.query(in: world)
    assert(boundaryQuery.contains(where: { $0.id == 9999 }), "Boundary point should be retrievable")
    
    // Test 5: Duplicate IDs should be deduplicated in query results
    let dup1 = Point(x: 10.0, y: 10.0, id: 42)
    let dup2 = Point(x: -10.0, y: -10.0, id: 42) // same id, different location
    lsm.insert(dup1)
    lsm.insert(dup2)
    let dupQuery = lsm.query(in: world)
    let dupMatches = dupQuery.filter { $0.id == 42 }
    assert(dupMatches.count == 1, "Duplicate IDs must be collapsed to a single result")
    
    print("All tests passed.")
}

// Execute tests
runTests()
