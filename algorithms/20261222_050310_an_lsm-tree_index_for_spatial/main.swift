var tree = LSMTree(memtableThreshold: 3)

// Test 1: Empty tree query
let emptyBox = BoundingBox(minX: 0, minY: 0, maxX: 10, maxY: 10)
assert(tree.queryRange(emptyBox).isEmpty, "Empty tree should return no results")

// Test 2: Single insertion
tree.insert(key: Point(x: 5, y: 5), value: "center")
var results = tree.queryRange(emptyBox)
assert(results.count == 1 && results.contains("center"), "Single point query failed")

// Test 3: Multiple insertions and range query
tree.insert(key: Point(x: 1, y: 1), value: "bottomLeft")
tree.insert(key: Point(x: 9, y: 9), value: "topRight")
tree.insert(key: Point(x: 5, y: 9), value: "topCenter")
tree.insert(key: Point(x: 9, y: 5), value: "rightCenter")
tree.insert(key: Point(x: 5, y: 1), value: "bottomCenter")

let box1 = BoundingBox(minX: 0, minY: 0, maxX: 5, maxY: 5)
results = tree.queryRange(box1)
assert(results.count == 3 && results.contains("center") && results.contains("bottomLeft") && results.contains("bottomCenter"), "Range query box1 failed")

let box2 = BoundingBox(minX: 5, minY: 5, maxX: 10, maxY: 10)
results = tree.queryRange(box2)
assert(results.count == 3 && results.contains("center") && results.contains("topRight") && results.contains("topCenter") && results.contains("rightCenter"), "Range query box2 failed")

// Test 4: Compaction and correctness after many inserts
var largeTree = LSMTree(memtableThreshold: 4)
for i in 0..<20 {
    let p = Point(x: Double(i), y: Double(i))
    largeTree.insert(key: p, value: "pt\(i)")
}
let queryBox = BoundingBox(minX: 0, minY: 0, maxX: 19, maxY: 19)
results = largeTree.queryRange(queryBox)
assert(results.count == 20, "All points should be retrieved after compaction")
for i in 0..<20 {
    assert(results.contains("pt\(i)"), "Missing pt\(i) after compaction")
}
assert(largeTree.tables.count <= 2, "Compaction should reduce tables to at most 2")

// Test 5: Duplicate key handling (latest value wins)
var dupTree = LSMTree(memtableThreshold: 2)
dupTree.insert(key: Point(x: 3, y: 3), value: "first")
dupTree.insert(key: Point(x: 3, y: 3), value: "second")
dupTree.insert(key: Point(x: 3, y: 3), value: "third")
let dupResults = dupTree.queryRange(BoundingBox(minX: 2, minY: 2, maxX: 4, maxY: 4))
assert(dupResults.count == 1 && dupResults.contains("third"), "Duplicate key should return latest value")

print("All tests passed.")
