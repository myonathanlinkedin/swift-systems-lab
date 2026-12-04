import Foundation

// Instantiate the algorithm for Int (Int conforms to BinaryInteger).
var interpolator = InterpolationSearch<Int>()

// Helper to invoke the search and assert expectations.
func assertSearch(_ array: [Int], target: Int, expected: Int?) {
    let result = interpolator.search(array, for: target)
    assert(result == expected, "Search failed for target \(target) in array \(array). Expected \(String(describing: expected)), got \(String(describing: result)).")
}

// 1. Basic functionality tests.
assertSearch([10, 20, 30, 40, 50], target: 30, expected: 2)
assertSearch([10, 20, 30, 40, 50], target: 35, expected: nil)

// 2. Edge cases: empty and single‑element arrays.
assertSearch([], target: 1, expected: nil)
assertSearch([5], target: 5, expected: 0)
assertSearch([5], target: 3, expected: nil)

// 3. Duplicates handling.
assertSearch([5, 5, 5, 5], target: 5, expected: 0) // any index is acceptable; we expect the first due to fallback.
assertSearch([1, 2, 2, 2, 3], target: 2, expected: 1) // first occurrence after low boundary.

// 4. Large uniformly distributed dataset.
let largeArray = Array(stride(from: 0, through: 1_000_000, by: 10))
assertSearch(largeArray, target: 500_000, expected: 50_000)
assertSearch(largeArray, target: 1_000_001, expected: nil)

// 5. Non‑uniform distribution (still sorted) – algorithm should still return correct result.
let nonUniform = [1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024]
assertSearch(nonUniform, target: 64, expected: 6)
assertSearch(nonUniform, target: 100, expected: nil)

// All assertions passed.
print("All interpolation search tests passed.")
