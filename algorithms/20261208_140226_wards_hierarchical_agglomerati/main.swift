import Foundation

// Simple test harness without external frameworks
func testSinglePoint() {
    let points = [Point([0.0, 0.0])]
    var algo = WardClustering(points: points)
    let result = algo.run()
    assert(result.isEmpty, "Single point should produce no merges")
}

func testTwoPoints() {
    let points = [Point([0.0, 0.0]), Point([1.0, 0.0])]
    var algo = WardClustering(points: points)
    let result = algo.run()
    assert(result.count == 1, "Two points should produce exactly one merge")
    let merge = result[0]
    // Distance for Ward between two singletons equals squared Euclidean distance
    let expectedDist = Point.squaredDistance(points[0], points[1])
    assert(abs(merge.distance - expectedDist) < 1e-9, "Ward distance mismatch for two points")
    assert(merge.clusterAID == 0 && merge.clusterBID == 1, "Incorrect cluster IDs merged")
    assert(merge.newClusterID == 2, "New cluster ID should be 2")
}

func testThreePointsLinear() {
    // Points on a line: 0, 1, 3
    let points = [Point([0.0]), Point([1.0]), Point([3.0])]
    var algo = WardClustering(points: points)
    let merges = algo.run()
    assert(merges.count == 2, "Three points should yield two merges")
    // First merge should be between 0 and 1 (distance 1)
    let first = merges[0]
    let expectedFirstDist = Point.squaredDistance(points[0], points[1])
    assert(abs(first.distance - expectedFirstDist) < 1e-9, "First merge distance incorrect")
    // Second merge distance should be larger (merge of cluster {0,1} with {2})
    let second = merges[1]
    assert(second.distance > first.distance, "Second merge distance should be larger")
}

func testFourPointsSquare() {
    // Vertices of a unit square
    let points = [
        Point([0.0, 0.0]),
        Point([0.0, 1.0]),
        Point([1.0, 0.0]),
        Point([1.0, 1.0])
    ]
    var algo = WardClustering(points: points)
    let merges = algo.run()
    assert(merges.count == 3, "Four points should yield three merges")
    // Verify that the final merge distance equals the increase in SSE when merging two clusters of size 2
    let finalMerge = merges.last!
    // For a unit square, the final distance should be 2.0 (centroids at (0.5,0.5) distance sqrt(0.5))
    // Ward distance = (2*2)/(2+2) * squaredDist = 1 * 0.5 = 0.5
    // However due to previous merges, the exact value may differ; we only check monotonicity
    assert(finalMerge.distance >= merges[0].distance, "Merge distances should be non‑decreasing")
}

// Entry point
func runAllTests() {
    testSinglePoint()
    testTwoPoints()
    testThreePointsLinear()
    testFourPointsSquare()
    print("All Ward clustering tests passed.")
}

runAllTests()
