import Foundation   // Only for command‑line execution; not required for algorithmic logic

// Edge‑case tests for FenwickTree
do {
    // Single‑element tree
    var ft = FenwickTree(1)
    ft.add(index: 0, delta: 5)
    assert(ft.prefixSum(0) == 5, "Single element prefix sum failed")
    assert(ft.rangeSum(0, 0) == 5, "Single element range sum failed")
    
    // Two‑element tree
    var ft2 = FenwickTree(2)
    ft2.add(index: 0, delta: 3)
    ft2.add(index: 1, delta: 7)
    assert(ft2.prefixSum(0) == 3, "Prefix sum index 0 failed")
    assert(ft2.prefixSum(1) == 10, "Prefix sum index 1 failed")
    assert(ft2.rangeSum(0, 1) == 10, "Range sum full failed")
    assert(ft2.rangeSum(1, 1) == 7, "Range sum single right failed")
}

// Randomized consistency test using FenwickTester
do {
    var tester = FenwickTester(size: 128)
    tester.applyRandomOperations(count: 5000, seed: 123456789)
}

// Additional deterministic scenario
do {
    var ft = FenwickTree(5)
    // Apply a known pattern: +1, +2, +3, +4, +5
    for i in 0..<5 {
        ft.add(index: i, delta: i + 1)
    }
    // Verify cumulative sums
    for i in 0..<5 {
        let expected = (i + 1) * (i + 2) / 2   // sum of 1..(i+1)
        assert(ft.prefixSum(i) == expected,
               "Deterministic prefix sum mismatch at index \(i)")
    }
    // Verify a middle range
    assert(ft.rangeSum(1, 3) == (2 + 3 + 4), "Deterministic range sum failed")
}

// If execution reaches this point, all assertions have passed
print("All FenwickTree tests passed.")
