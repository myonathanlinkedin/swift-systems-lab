import Foundation

// Simple assertion helper.
@inline(__always)
func assertEqual<T: Equatable>(_ lhs: T, _ rhs: T, _ message: String = "") {
    if lhs != rhs {
        fatalError("Assertion failed: \(message) Expected \(rhs), got \(lhs)")
    }
}

// Unit Tests
func runTests() {
    // Test 1: Basic insertion and range query without flushing.
    var tree1 = LSMHBTree()
    tree1.insert(key: 10, value: "ten")
    tree1.insert(key: 20, value: "twenty")
    tree1.insert(key: 30, value: "thirty")
    let res1 = tree1.rangeQuery(low: 15, high: 25)
    assertEqual(res1, ["twenty"], "Test 1")
    
    // Test 2: Flush triggered by threshold and range spanning memtable + run.
    var tree2 = LSMHBTree()
    // Insert 5 items to trigger flush (threshold = 5).
    tree2.insert(key: 5, value: "five")
    tree2.insert(key: 15, value: "fifteen")
    tree2.insert(key: 25, value: "twenty‑five")
    tree2.insert(key: 35, value: "thirty‑five")
    tree2.insert(key: 45, value: "forty‑five") // flush occurs here
    // Memtable is now empty; add newer entries.
    tree2.insert(key: 12, value: "twelve")
    tree2.insert(key: 22, value: "twenty‑two")
    // Range query should merge run + memtable.
    let res2 = tree2.rangeQuery(low: 10, high: 30)
    assertEqual(res2, ["twelve", "fifteen", "twenty‑two", "twenty‑five"], "Test 2")
    
    // Test 3: Duplicate keys – newer value should win.
    var tree3 = LSMHBTree()
    tree3.insert(key: 1, value: "one")
    tree3.insert(key: 2, value: "two")
    tree3.insert(key: 3, value: "three")
    tree3.insert(key: 4, value: "four")
    tree3.insert(key: 5, value: "five") // flush
    // Overwrite key 3 in memtable.
    tree3.insert(key: 3, value: "THREE")
    let res3 = tree3.rangeQuery(low: 1, high: 5)
    // Expect updated value for key 3.
    assertEqual(res3, ["one", "two", "THREE", "four", "five"], "Test 3")
    
    // Test 4: Empty range returns empty array.
    var tree4 = LSMHBTree()
    tree4.insert(key: 100, value: "hundred")
    let res4 = tree4.rangeQuery(low: 200, high: 300)
    assertEqual(res4, [], "Test 4")
    
    // Test 5: Multiple flushes and hierarchical index correctness.
    var tree5 = LSMHBTree()
    // First flush.
    for i in 1...5 { tree5.insert(key: i * 10, value: "v\(i)") } // flush
    // Second flush.
    for i in 6...10 { tree5.insert(key: i * 10, value: "v\(i)") } // flush
    // Add newer keys without flushing.
    tree5.insert(key: 55, value: "v55")
    tree5.insert(key: 65, value: "v65")
    // Query across all runs.
    let res5 = tree5.rangeQuery(low: 30, high: 70)
    // Expected order: 30,40,50,55,60,65,70
    let expected5 = ["v3", "v4", "v5", "v55", "v6", "v65", "v7"]
    assertEqual(res5, expected5, "Test 5")
    
    // Test 6: Verify that flushing an empty memtable does nothing.
    var tree6 = LSMHBTree()
    tree6.flush() // should be a no‑op
    assertEqual(tree6.runs.count, 0, "Test 6 - runs count")
    assertEqual(tree6.memtable.isEmpty, true, "Test 6 - memtable empty")
    
    print("All tests passed.")
}

// Execute tests.
runTests()
