import Foundation

func runTests() {
    // Test 1: Basic set/get high precision
    var cache = MixedPrecisionKVCache<String>(capacity: 3)
    cache.set(key: "a", value: 1.234567890123)
    if let val = cache.get(key: "a") as? Double {
        assert(val == 1.234567890123, "Test 1 failed: value mismatch")
    } else {
        assertionFailure("Test 1 failed: value not found")
    }

    // Test 2: Set low precision
    cache.set(key: "b", value: Float(3.14159))
    if let val = cache.get(key: "b") as? Float {
        assert(val == Float(3.14159), "Test 2 failed: value mismatch")
    } else {
        assertionFailure("Test 2 failed: value not found")
    }

    // Test 3: Promote low to high
    cache.promote(key: "b")
    if let val = cache.get(key: "b") as? Double {
        assert(val == Double(3.14159), "Test 3 failed: promotion mismatch")
    } else {
        assertionFailure("Test 3 failed: value not found after promotion")
    }

    // Test 4: Demote high to low
    cache.demote(key: "a")
    if let val = cache.get(key: "a") as? Float {
        assert(val == Float(1.234567890123), "Test 4 failed: demotion mismatch")
    } else {
        assertionFailure("Test 4 failed: value not found after demotion")
    }

    // Test 5: Eviction order (LRU)
    cache.set(key: "c", value: 2.71828)
    cache.set(key: "d", value: 0.57721) // should evict "b" (least recently used)
    assert(cache.currentKeys().contains("b") == false, "Test 5 failed: 'b' should be evicted")
    assert(cache.currentKeys().contains("a") && cache.currentKeys().contains("c") && cache.currentKeys().contains("d"),
           "Test 5 failed: remaining keys incorrect")

    // Test 6: Capacity enforcement
    cache.set(key: "e", value: 1.61803) // evicts "a"
    assert(cache.currentKeys().contains("a") == false, "Test 6 failed: 'a' should be evicted")
    assert(cache.currentKeys().count == 3, "Test 6 failed: cache size incorrect")

    // Test 7: Update existing key
    cache.set(key: "c", value: 42.0)
    if let val = cache.get(key: "c") as? Double {
        assert(val == 42.0, "Test 7 failed: update mismatch")
    } else {
        assertionFailure("Test 7 failed: value not found after update")
    }

    // Test 8: Get non-existent key
    assert(cache.get(key: "nonexistent") == nil, "Test 8 failed: should return nil")

    // Test 9: Promote non-existent key (no crash)
    cache.promote(key: "ghost")
    // Test 10: Demote non-existent key (no crash)
    cache.demote(key: "ghost")

    // Test 11: Recency update on get
    cache.get(key: "d") // access 'd' to make it most recent
    cache.set(key: "f", value: 3.0) // should evict 'e' (now LRU)
    assert(cache.currentKeys().contains("e") == false, "Test 11 failed: 'e' should be evicted after recency update")

    print("All tests passed.")
}

runTests()
