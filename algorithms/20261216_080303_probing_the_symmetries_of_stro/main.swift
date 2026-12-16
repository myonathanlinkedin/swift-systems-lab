import Foundation

// Helper to report test results
func assertTrue(_ condition: Bool, _ message: String) {
    assert(condition, message)
}

// Test 1: Petersen graph is strongly regular with (10,3,0,1)
var g1 = Graph.petersen()
assertTrue(g1.isUndirected(), "Petersen must be undirected")
assertTrue(g1.isStronglyRegular(), "Petersen should be strongly regular")
if let params = g1.parametersIfStronglyRegular() {
    assertTrue(params.k == 3 && params.lambda == 0 && params.mu == 1,
               "Petersen parameters mismatch")
}

// Test 2: Complement of Petersen is also SRG with (10,6,3,4)
let compPetersen = g1.complement()
assertTrue(compPetersen.isStronglyRegular(), "Complement of Petersen should be SRG")
if let params = compPetersen.parametersIfStronglyRegular() {
    assertTrue(params.k == 6 && params.lambda == 3 && params.mu == 4,
               "Complement Petersen parameters mismatch")
}

// Test 3: Automorphism count of Petersen equals 120
let autoCount = g1.automorphismCount()
assertTrue(autoCount == 120, "Petersen automorphism count should be 120, got \(autoCount)")

// Test 4: Paley graph of order 9 is SRG with (9,4,1,2)
let g2 = Graph.paley9()
assertTrue(g2.isStronglyRegular(), "Paley9 should be strongly regular")
if let params = g2.parametersIfStronglyRegular() {
    assertTrue(params.k == 4 && params.lambda == 1 && params.mu == 2,
               "Paley9 parameters mismatch")
}

// Test 5: Petersen and Paley9 are not isomorphic
assertTrue(!Graph.areIsomorphic(g1, g2), "Petersen and Paley9 must not be isomorphic")

// Test 6: Petersen isomorphic to itself (different instance)
let g1Copy = Graph.petersen()
assertTrue(Graph.areIsomorphic(g1, g1Copy), "Two Petersen instances must be isomorphic")

// Test 7: Small non‑regular graph should not be SRG
let smallAdj: [[Bool]] = [
    [false, true, false],
    [true, false, true],
    [false, true, false]
]
let smallGraph = Graph(smallAdj)
assertTrue(!smallGraph.isStronglyRegular(), "Path of length 2 is not SRG")

// Test 8: Automorphism count of a 3‑cycle (triangle) is 6
let triangleAdj: [[Bool]] = [
    [false, true, true],
    [true, false, true],
    [true, true, false]
]
let triangle = Graph(triangleAdj)
assertTrue(triangle.isStronglyRegular(), "Triangle is SRG")
assertTrue(triangle.automorphismCount() == 6, "Triangle automorphisms should be 6")

print("All tests passed.")
