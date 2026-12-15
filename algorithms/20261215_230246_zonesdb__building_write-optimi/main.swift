import Foundation

func testBasicOperations() {
    let db = ZonesDB(zoneCapacity: 64, maxZonesBeforeMerge: 3)
    db.put(key: "a", value: Data([1, 2, 3]))
    db.put(key: "b", value: Data([4, 5]))
    assert(db.get(key: "a") == Data([1, 2, 3]))
    assert(db.get(key: "b") == Data([4, 5]))
    assert(db.zoneCount() == 1)
}

func testOverwrite() {
    let db = ZonesDB(zoneCapacity: 64, maxZonesBeforeMerge: 3)
    db.put(key: "x", value: Data([0]))
    db.put(key: "x", value: Data([9, 9]))
    assert(db.get(key: "x") == Data([9, 9]))
    // Old entry is tombstoned; zone count stays >= 1
    assert(db.zoneCount() >= 1)
}

func testDelete() {
    let db = ZonesDB(zoneCapacity: 64, maxZonesBeforeMerge: 3)
    db.put(key: "k", value: Data([7]))
    db.delete(key: "k")
    assert(db.get(key: "k") == nil)
    assert(db.zoneCount() >= 1)
}

func testMergeBehaviour() {
    // Small zones force multiple allocations and merges
    let db = ZonesDB(zoneCapacity: 32, maxZonesBeforeMerge: 2)
    for i in 0..<10 {
        let key = "key\(i)"
        let value = Data(repeating: UInt8(i), count: 5)
        db.put(key: key, value: value)
    }
    // After many puts, merges should have reduced zone count
    assert(db.zoneCount() <= 3)
    // Verify all keys are still retrievable
    for i in 0..<10 {
        let key = "key\(i)"
        let expected = Data(repeating: UInt8(i), count: 5)
        assert(db.get(key: key) == expected)
    }
    // Waste should be less than total capacity of existing zones
    assert(db.totalWaste() < db.zoneCount() * 32)
}

func runAllTests() {
    testBasicOperations()
    testOverwrite()
    testDelete()
    testMergeBehaviour()
    print("All ZonesDB tests passed.")
}

runAllTests()
