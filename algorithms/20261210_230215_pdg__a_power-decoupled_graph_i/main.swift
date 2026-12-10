import Foundation

// Helper to generate random high‑dimensional points
func randomPoint(dimension: Int, lower: Double = -100.0, upper: Double = 100.0) -> Point {
    var coords: [Double] = []
    for _ in 0..<dimension {
        let value = Double.random(in: lower...upper)
        coords.append(value)
    }
    return Point(coords)
}

// Unit test harness
func runTests() {
    // Test parameters
    let dimensions = [2, 5, 10]
    let datasetSizes = [0, 1, 5, 20]
    let ks = [0, 1, 3, 10]

    for dim in dimensions {
        for size in datasetSizes {
            // Build dataset
            var points: [Point] = []
            for _ in 0..<size {
                points.append(randomPoint(dimension: dim))
            }

            for k in ks {
                // Build index (k for neighbor graph may be independent of query k)
                let graphK = max(1, k)   // ensure at least 1 neighbor for graph construction
                let index = PDGIndex(points: points, k: graphK)

                // Perform multiple random queries
                let queryCount = 5
                for _ in 0..<queryCount {
                    let query = randomPoint(dimension: dim)

                    let pdgResult = index.reverseKNN(query: query, k: k).sorted()
                    let bruteResult = bruteForceReverseKNN(points: points, query: query, k: k).sorted()

                    assert(pdgResult == bruteResult,
                           "Mismatch in reverse kNN (dim:\(dim), size:\(size), k:\(k)). PDG:\(pdgResult) Brute:\(bruteResult)")
                }
            }
        }
    }

    // Edge case: k larger than dataset size
    let points = [Point([0.0, 0.0]), Point([1.0, 1.0])]
    let index = PDGIndex(points: points, k: 5)
    let query = Point([0.5, 0.5])
    let result = index.reverseKNN(query: query, k: 5).sorted()
    let expected = bruteForceReverseKNN(points: points, query: query, k: 5).sorted()
    assert(result == expected, "Edge case k > n failed")

    // Edge case: duplicate points
    let dupPoints = [Point([1.0, 1.0]), Point([1.0, 1.0]), Point([2.0, 2.0])]
    let dupIndex = PDGIndex(points: dupPoints, k: 2)
    let dupQuery = Point([1.0, 1.0])
    let dupResult = dupIndex.reverseKNN(query: dupQuery, k: 1).sorted()
    let dupExpected = bruteForceReverseKNN(points: dupPoints, query: dupQuery, k: 1).sorted()
    assert(dupResult == dupExpected, "Duplicate points case failed")

    print("All tests passed.")
}

// Execute tests
runTests()
