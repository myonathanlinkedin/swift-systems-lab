import Foundation

// Simple helper to create a Point from a variadic list of Doubles.
func pt(_ values: Double...) -> Point {
    return Point(values)
}

// Unit test suite for WardClustering.
func testWardClusteringBasic() {
    // Four points forming two obvious clusters.
    let data: [Point] = [
        pt(0.0, 0.0),
        pt(0.0, 1.0),
        pt(5.0, 5.0),
        pt(5.0, 6.0)
    ]

    var algo = WardClustering(points: data)

    // Request two clusters.
    let result2 = algo.run(targetClusterCount: 2)
    assert(result2.count == 2, "Expected exactly 2 clusters")
    // Verify composition (order may vary).
    let clusterSizes = result2.map { $0.count }.sorted()
    assert(clusterSizes == [2, 2], "Each cluster should contain 2 points")

    // Ensure that points close together are grouped.
    let firstCluster = result2.first { $0.contains(pt(0.0, 0.0)) }!
    assert(firstCluster.contains(pt(0.0, 1.0)), "Points (0,0) and (0,1) should be together")
    let secondCluster = result2.first { $0.contains(pt(5.0, 5.0)) }!
    assert(secondCluster.contains(pt(5.0, 6.0)), "Points (5,5) and (5,6) should be together")
}

func testWardClusteringSingleCluster() {
    let data: [Point] = [
        pt(1.0, 2.0),
        pt(2.0, 3.0),
        pt(3.0, 4.0)
    ]
    var algo = WardClustering(points: data)
    let result = algo.run(targetClusterCount: 1)
    assert(result.count == 1, "Should produce a single cluster")
    assert(result[0].count == data.count, "All points must be present in the single cluster")
}

func testWardClusteringIdentity() {
    // When target count equals number of points, each point stays separate.
    let data: [Point] = [
        pt(1.0),
        pt(2.0),
        pt(3.0)
    ]
    var algo = WardClustering(points: data)
    let result = algo.run(targetClusterCount: data.count)
    assert(result.count == data.count, "Cluster count should equal point count")
    for cluster in result {
        assert(cluster.count == 1, "Each cluster must contain exactly one point")
    }
}

// Run all tests.
func runAllTests() {
    testWardClusteringBasic()
    testWardClusteringSingleCluster()
    testWardClusteringIdentity()
    print("All WardClustering tests passed.")
}

// Entry point.
runAllTests()
