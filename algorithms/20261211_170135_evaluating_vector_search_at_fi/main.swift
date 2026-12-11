import Foundation

// Helper to generate a deterministic vector given an identifier.
func generateVector(id: Int, dimension: Int) -> Vector {
    var comps: [Double] = []
    for d in 0..<dimension {
        // Simple deterministic formula: (id + d) * 0.1
        comps.append(Double(id + d) * 0.1)
    }
    return Vector(comps)
}

// Unit test harness.
func runTests() {
    // Test 1: Basic functionality with small dataset.
    let dimension = 3
    let dbSize = 10
    let querySize = 4
    let k = 5

    var database: [Vector] = []
    for i in 0..<dbSize {
        database.append(generateVector(id: i, dimension: dimension))
    }

    var queries: [Vector] = []
    for i in 0..<querySize {
        queries.append(generateVector(id: i + 100, dimension: dimension))
    }

    // Exact search (ground truth).
    let groundTruth = exactSearch(database: database, queries: queries, k: k)

    // Simulate an approximate method:
    // For each query, keep the first two true neighbors, then fill the rest with random indices.
    var approxResults: [SearchResult] = []
    var rng = SystemRandomNumberGenerator()
    for result in groundTruth {
        var approxNeighbors: [Neighbor] = []
        // Preserve first two correct neighbors (if they exist).
        let keepCount = min(2, result.neighbors.count)
        approxNeighbors.append(contentsOf: result.neighbors.prefix(keepCount))

        // Fill remaining slots with random distinct indices not already present.
        var usedIndices = Set(approxNeighbors.map { $0.index })
        while approxNeighbors.count < k {
            let randomIdx = Int.random(in: 0..<dbSize, using: &rng)
            if usedIndices.contains(randomIdx) { continue }
            // Assign a dummy distance (larger than any real distance) to keep ordering stable.
            let dummyDist = Double.greatestFiniteMagnitude
            approxNeighbors.append(Neighbor(index: randomIdx, distance: dummyDist))
            usedIndices.insert(randomIdx)
        }

        // Ensure ordering: correct neighbors first (already sorted), then random ones.
        approxResults.append(SearchResult(queryIndex: result.queryIndex, neighbors: approxNeighbors))
    }

    // Evaluate recall.
    let metrics = evaluateRecall(atK: k, groundTruth: groundTruth, approxResults: approxResults)

    // Assertions.
    assert(metrics.perQueryRecall.count == querySize, "Recall array length mismatch.")
    for recall in metrics.perQueryRecall {
        assert(recall >= 0.0 && recall <= 1.0, "Recall out of bounds: \(recall)")
    }
    // Since we kept exactly two correct neighbors per query (or fewer if k < 2),
    // expected recall per query is 2/k (or less if ground truth had fewer than 2 neighbors).
    let expectedRecall = Double(min(2, k)) / Double(k)
    let tolerance = 1e-9
    for recall in metrics.perQueryRecall {
        assert(abs(recall - expectedRecall) < tolerance,
               "Recall deviates from expected value. Got \(recall), expected \(expectedRecall)")
    }

    // Test 2: Edge case with empty database.
    let emptyDB: [Vector] = []
    let emptyQueries = [generateVector(id: 0, dimension: dimension)]
    let emptyGT = exactSearch(database: emptyDB, queries: emptyQueries, k: k)
    let emptyApprox = exactSearch(database: emptyDB, queries: emptyQueries, k: k) // same as ground truth
    let emptyMetrics = evaluateRecall(atK: k, groundTruth: emptyGT, approxResults: emptyApprox)
    assert(emptyMetrics.averageRecall == 1.0, "Recall should be perfect when no items exist.")

    // Test 3: k larger than database size.
    let smallDB = [generateVector(id: 0, dimension: dimension),
                   generateVector(id: 1, dimension: dimension)]
    let smallQueries = [generateVector(id: 42, dimension: dimension)]
    let largeK = 10
    let gtLargeK = exactSearch(database: smallDB, queries: smallQueries, k: largeK)
    // Approximate result identical to ground truth.
    let approxLargeK = gtLargeK
    let metricsLargeK = evaluateRecall(atK: largeK, groundTruth: gtLargeK, approxResults: approxLargeK)
    assert(metricsLargeK.averageRecall == 1.0, "Recall should be perfect when approximate equals ground truth, even if k > db size.")

    // Test 4: Zero k (should be vacuously perfect recall).
    let zeroKMetrics = evaluateRecall(atK: 0, groundTruth: groundTruth, approxResults: approxResults)
    for recall in zeroKMetrics.perQueryRecall {
        assert(recall == 1.0, "Recall with k=0 must be 1.0")
    }

    print("All tests passed. Average recall (k=\(k)): \(metrics.averageRecall)")
}

// Execute tests.
runTests()
