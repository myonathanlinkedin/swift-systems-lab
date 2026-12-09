import Foundation

// Helper to compare two 2‑D Float arrays for equality.
func arraysEqual(_ a: [[Float]], _ b: [[Float]]) -> Bool {
    guard a.count == b.count else { return false }
    for (rowA, rowB) in zip(a, b) {
        if rowA != rowB { return false }
    }
    return true
}

// Unit Test 1: Basic append and retrieve without overflow.
do {
    var cache = KVCache(numLayers: 1, capacity: 3)

    cache.append(layer: 0, key: [1.0], value: [10.0])
    cache.append(layer: 0, key: [2.0], value: [20.0])
    cache.append(layer: 0, key: [3.0], value: [30.0])

    assert(cache.storedCount() == 3, "Stored count should be 3")

    let (keys, values) = cache.retrieve(layer: 0, start: 0, length: 3)
    assert(arraysEqual(keys, [[1.0], [2.0], [3.0]]), "Keys mismatch in Test 1")
    assert(arraysEqual(values, [[10.0], [20.0], [30.0]]), "Values mismatch in Test 1")
}

// Unit Test 2: Overwrite behavior after capacity is exceeded.
do {
    var cache = KVCache(numLayers: 1, capacity: 3)

    cache.append(layer: 0, key: [1.0], value: [10.0])
    cache.append(layer: 0, key: [2.0], value: [20.0])
    cache.append(layer: 0, key: [3.0], value: [30.0])
    cache.append(layer: 0, key: [4.0], value: [40.0]) // overwrites the oldest (1.0)

    assert(cache.storedCount() == 3, "Stored count should remain at capacity (3)")

    let (keysAll, valuesAll) = cache.retrieve(layer: 0, start: 0, length: 3)
    assert(arraysEqual(keysAll, [[2.0], [3.0], [4.0]]), "Keys after overwrite mismatch")
    assert(arraysEqual(valuesAll, [[20.0], [30.0], [40.0]]), "Values after overwrite mismatch")

    // Retrieve a sub‑slice starting from the second oldest entry.
    let (keysSub, valuesSub) = cache.retrieve(layer: 0, start: 1, length: 2)
    assert(arraysEqual(keysSub, [[3.0], [4.0]]), "Sub‑slice keys mismatch")
    assert(arraysEqual(valuesSub, [[30.0], [40.0]]), "Sub‑slice values mismatch")
}

// Unit Test 3: Multiple layers handling.
do {
    var cache = KVCache(numLayers: 2, capacity: 2)

    // Layer 0 entries
    cache.append(layer: 0, key: [1.0, 1.1], value: [10.0, 10.1])
    cache.append(layer: 0, key: [2.0, 2.1], value: [20.0, 20.1])

    // Layer 1 entries
    cache.append(layer: 1, key: [100.0], value: [1000.0])
    cache.append(layer: 1, key: [200.0], value: [2000.0])

    // Verify layer 0
    let (k0, v0) = cache.retrieve(layer: 0, start: 0, length: 2)
    assert(arraysEqual(k0, [[1.0, 1.1], [2.0, 2.1]]), "Layer 0 keys mismatch")
    assert(arraysEqual(v0, [[10.0, 10.1], [20.0, 20.1]]), "Layer 0 values mismatch")

    // Verify layer 1
    let (k1, v1) = cache.retrieve(layer: 1, start: 0, length: 2)
    assert(arraysEqual(k1, [[100.0], [200.0]]), "Layer 1 keys mismatch")
    assert(arraysEqual(v1, [[1000.0], [2000.0]]), "Layer 1 values mismatch")
}

// Unit Test 4: Edge cases – requesting zero length slice.
do {
    var cache = KVCache(numLayers: 1, capacity: 5)
    cache.append(layer: 0, key: [42.0], value: [420.0])

    let (emptyKeys, emptyValues) = cache.retrieve(layer: 0, start: 0, length: 0)
    assert(emptyKeys.isEmpty && emptyValues.isEmpty, "Zero‑length slice should be empty")
}

// If execution reaches this point, all assertions have passed.
print("All KVCache unit tests passed.")
