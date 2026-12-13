@main
struct Main {
    static func main() async {
        // ----- Test 1: Classic graph with negative edges (no negative cycles) -----
        var g = Graph(vertexCount: 5)
        g.addEdge(from: 0, to: 1, weight: 6)
        g.addEdge(from: 0, to: 2, weight: 7)
        g.addEdge(from: 1, to: 2, weight: 8)
        g.addEdge(from: 1, to: 3, weight: 5)
        g.addEdge(from: 1, to: 4, weight: -4)
        g.addEdge(from: 2, to: 3, weight: -3)
        g.addEdge(from: 2, to: 4, weight: 9)
        g.addEdge(from: 3, to: 1, weight: -2)
        g.addEdge(from: 4, to: 0, weight: 2)
        g.addEdge(from: 4, to: 3, weight: 7)

        var algo = ParallelBellmanFordPrivacyPreserving(graph: g)
        let distances = await algo.run(source: 0)

        let expected: [Int: Int] = [
            0: 0,
            1: 2,
            2: 7,
            3: 4,
            4: -2
        ]

        for (vertex, expDist) in expected {
            let computed = distances[vertex]!
            assert(computed == expDist, "Vertex \(vertex) expected \(expDist) got \(computed)")
        }

        // ----- Test 2: Isolated source vertex -----
        var isolated = Graph(vertexCount: 3)
        isolated.addEdge(from: 0, to: 1, weight: 10)

        var algo2 = ParallelBellmanFordPrivacyPreserving(graph: isolated)
        let d2 = await algo2.run(source: 2) // vertex 2 has no incident edges

        assert(d2[2] == 0, "Isolated source distance must be 0")
        assert(d2[0] == EncryptedWeight.infinity.reveal(), "Unreachable vertex distance should be INF")
        assert(d2[1] == EncryptedWeight.infinity.reveal(), "Unreachable vertex distance should be INF")

        // ----- Test 3: Single‑vertex graph -----
        var single = Graph(vertexCount: 1)
        var algo3 = ParallelBellmanFordPrivacyPreserving(graph: single)
        let d3 = await algo3.run(source: 0)
        assert(d3[0] == 0, "Single vertex distance must be 0")

        // All assertions passed
    }
}
