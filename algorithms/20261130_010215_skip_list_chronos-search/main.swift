import Foundation

// Helper to assert equality of optional values
func assertEqual<T: Equatable>(_ lhs: T?, _ rhs: T?, _ message: String = "") {
    assert(lhs == rhs, message)
}

// Unit Tests
func testEmptySearch() {
    var list = SkipList<Int, String>()
    assert(list.search(42) == nil, "Search in empty list should return nil")
}

func testInsertAndSearch() {
    var list = SkipList<Int, String>()
    let pairs = [(5, "five"), (1, "one"), (3, "three")]
    for (k, v) in pairs {
        list.insert(key: k, value: v)
    }
    for (k, v) in pairs {
        assertEqual(list.search(k), v, "Value for key \(k) should be \(v)")
    }
}

func testUpdateExistingKey() {
    var list = SkipList<Int, String>()
    list.insert(key: 10, value: "ten")
    assertEqual(list.search(10), "ten")
    list.insert(key: 10, value: "TEN")
    assertEqual(list.search(10), "TEN", "Existing key should be updated")
}

func testDelete() {
    var list = SkipList<Int, String>()
    let keys = [2, 4, 6, 8]
    for k in keys {
        list.insert(key: k, value: "\(k)")
    }
    let removed = list.delete(6)
    assert(removed, "Key 6 should be removed")
    assert(list.search(6) == nil, "Deleted key should not be found")
    let notRemoved = list.delete(7)
    assert(!notRemoved, "Non‑existent key deletion should return false")
}

func testOrderPreservation() {
    var list = SkipList<Int, String>()
    let shuffled = [7, 2, 9, 1, 5]
    for k in shuffled {
        list.insert(key: k, value: "\(k)")
    }
    let sortedKeys = list.allKeys()
    assert(sortedKeys == shuffled.sorted(), "Keys should be in ascending order")
}

func testRandomLevelBound() {
    var list = SkipList<Int, String>(maxLevel: 8, probability: 0.5)
    for i in 0..<1000 {
        list.insert(key: i, value: "\(i)")
    }
    // The internal currentLevel should never exceed maxLevel
    // Since currentLevel is private, we indirectly test by ensuring no crash and order holds.
    let keys = list.allKeys()
    assert(keys == (0..<1000).map { $0 }, "All inserted keys must be present and ordered")
}

func testDeterministicBehaviour() {
    var listA = SkipList<Int, String>()
    var listB = SkipList<Int, String>()
    let data = (0..<50).shuffled()
    for k in data {
        listA.insert(key: k, value: "A\(k)")
        listB.insert(key: k, value: "B\(k)")
    }
    // Both lists should have identical key ordering despite different values
    assert(listA.allKeys() == listB.allKeys(), "Deterministic RNG should produce identical structure")
}

// Execute Tests
func runAllTests() {
    testEmptySearch()
    testInsertAndSearch()
    testUpdateExistingKey()
    testDelete()
    testOrderPreservation()
    testRandomLevelBound()
    testDeterministicBehaviour()
    print("All SkipList tests passed.")
}

runAllTests()
