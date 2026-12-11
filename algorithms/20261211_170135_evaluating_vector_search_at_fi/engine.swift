import Foundation

// Compute Euclidean distance between two vectors.
// If dimensions differ, the missing components are treated as zero.
public func euclideanDistance(_ a: Vector, _ b: Vector) -> Double {
    let maxDim = max(a.components.count, b.components.count)
    var sumSquares: Double = 0.0
    for i in 0..<maxDim {
        let av = i < a.components.count ? a.components[i] : 0.0
        let bv = i < b.components.count ? b.components[i] : 0.0
        let diff = av - bv
        sumSquares += diff * diff
    }
    return (sumSquares).squareRoot()
}

// Exact linear scan search: returns top‑k nearest neighbors for each query.
public func exactSearch(database: [Vector], queries: [Vector], k: Int) -> [SearchResult] {
    // Guard against degenerate parameters.
    let effectiveK = max(0, min(k, database.count))
    var results: [SearchResult] = []

    for (qIdx, query) in queries.enumerated() {
        var neighbors: [Neighbor] = []
        for (dIdx, datum) in database.enumerated() {
            let dist = euclideanDistance(query, datum)
            neighbors.append(Neighbor(index: dIdx, distance: dist))
        }
        // Sort by distance and keep only top‑k.
        neighbors.sort()
        let topK = Array(neighbors.prefix(effectiveK))
        results.append(SearchResult(queryIndex: qIdx, neighbors: topK))
    }
    return results
}

// Evaluate recall at a fixed k.
// groundTruth and approxResults must be aligned by queryIndex.
public func evaluateRecall(atK k: Int,
                           groundTruth: [SearchResult],
                           approxResults: [SearchResult]) -> EvaluationMetrics {
    precondition(groundTruth.count == approxResults.count,
                 "Ground truth and approximate results must have the same number of queries.")
    let effectiveK = max(0, k)

    var perQueryRecall: [Double] = []
    for i in 0..<groundTruth.count {
        let gtNeighbors = groundTruth[i].neighbors
        let approxNeighbors = approxResults[i].neighbors

        // If k exceeds available neighbors, truncate both sets.
        let limit = min(effectiveK, min(gtNeighbors.count, approxNeighbors.count))

        if limit == 0 {
            perQueryRecall.append(1.0) // Vacuously perfect recall when nothing is requested.
            continue
        }

        let gtSet = Set(gtNeighbors.prefix(limit).map { $0.index })
        let approxSet = Set(approxNeighbors.prefix(limit).map { $0.index })
        let intersectCount = gtSet.intersection(approxSet).count
        let recall = Double(intersectCount) / Double(limit)
        perQueryRecall.append(recall)
    }

    let avgRecall = perQueryRecall.reduce(0.0, +) / Double(perQueryRecall.count)
    return EvaluationMetrics(averageRecall: avgRecall, perQueryRecall: perQueryRecall)
}
