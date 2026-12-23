import Foundation

// Simple test harness.
func assertEqual<T: Equatable>(_ a: T, _ b: T, _ message: String = "") {
    if a != b {
        fatalError("Assertion failed: \(message) Expected \(b), got \(a)")
    }
}

func assertTrue(_ condition: Bool, _ message: String = "") {
    if !condition {
        fatalError("Assertion failed: \(message)")
    }
}

// Unit tests for LSMTree.
func testBasicPutGet() {
    var lsm = LSMTree(memTableThreshold: 3)
    lsm.put(key: "apple", value: "red")
    lsm.put(key: "banana", value: "yellow")
    // Not flushed yet.
    assertEqual(lsm.currentMemTableCount(), 2, "MemTable count after two puts")
    assertEqual(lsm.get("apple"), "red", "Get existing key before flush")
    assertEqual(lsm.get("banana"), "yellow", "Get second key before flush")
    assertEqual(lsm.get("cherry"), nil, "Get missing key")
    // Trigger flush.
    lsm.put(key: "cherry", value: "dark red")
    assertEqual(lsm.currentMemTableCount(), 0, "MemTable should be empty after flush")
    assertEqual(lsm.sstableCount(), 1, "One SSTable after first flush")
    // Verify values after flush.
    assertEqual(lsm.get("banana"), "yellow", "Get after flush")
    assertEqual(lsm.get("cherry"), "dark red", "Get newly flushed key")
}

func testOverwriteAndCompaction() {
    var lsm = LSMTree(memTableThreshold: 2)
    // First batch.
    lsm.put(key: "k1", value: "v1")
    lsm.put(key: "k2", value: "v2") // flush -> SSTable0
    // Second batch.
    lsm.put(key: "k1", value: "v1b") // overwrite in memtable
    lsm.put(key: "k3", value: "v3") // flush -> SSTable1
    // At this point we have two SSTables and an empty memtable.
    assertEqual(lsm.sstableCount(), 2, "Two SSTables before compaction")
    // Verify that newer value wins.
    assertEqual(lsm.get("k1"), "v1b", "Overwrite should be visible")
    // Force compaction.
    lsm.compact()
    assertEqual(lsm.sstableCount(), 1, "One SSTable after compaction")
    // Ensure data integrity post‑compaction.
    assertEqual(lsm.get("k1"), "v1b", "Value after compaction")
    assertEqual(lsm.get("k2"), "v2", "Second key after compaction")
    assertEqual(lsm.get("k3"), "v3", "Third key after compaction")
}

func testRangeQueries() {
    var lsm = LSMTree(memTableThreshold: 3)
    let keys = ["alpha", "beta", "gamma", "delta", "epsilon", "zeta"]
    for (i, k) in keys.enumerated() {
        lsm.put(key: k, value: "v\(i)")
    }
    // At this point a flush has occurred (threshold 3) and another flush may have happened.
    let rangeAll = lsm.range(start: "a", end: "z")
    assertEqual(rangeAll.count, keys.count, "Range all should return all keys")
    // Verify ordering.
    let sortedKeys = keys.sorted()
    for (idx, pair) in rangeAll.enumerated() {
        assertEqual(pair.0, sortedKeys[idx], "Range order at index \(idx)")
    }
    // Sub‑range.
    let sub = lsm.range(start: "beta", end: "epsilon")
    let expected = ["beta", "delta", "epsilon"]
    assertEqual(sub.map { $0.0 }, expected, "Sub‑range result")
}

func testEdgeCases() {
    var lsm = LSMTree(memTableThreshold: 5)
    // Empty tree queries.
    assertEqual(lsm.get("nothing"), nil, "Get on empty tree")
    assertTrue(lsm.range(start: "a", end: "z").isEmpty, "Range on empty tree")
    // Insert duplicate keys without flush.
    lsm.put(key: "dup", value: "first")
    lsm.put(key: "dup", value: "second")
    assertEqual(lsm.get("dup"), "second", "Duplicate key before flush")
    // Flush and ensure latest persists.
    lsm.flush()
    assertEqual(lsm.get("dup"), "second", "Duplicate key after flush")
}

// Execute all tests.
func runAllTests() {
    testBasicPutGet()
    testOverwriteAndCompaction()
    testRangeQueries()
    testEdgeCases()
    print("All LSMTree tests passed.")
}

// Entry point.
runAllTests()
