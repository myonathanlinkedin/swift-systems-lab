import Foundation

struct Point: Comparable, Equatable {
    let x: Double
    let y: Double

    static func < (lhs: Point, rhs: Point) -> Bool {
        if lhs.x != rhs.x { return lhs.x < rhs.x }
        return lhs.y < rhs.y
    }

    static func == (lhs: Point, rhs: Point) -> Bool {
        return lhs.x == rhs.x && lhs.y == rhs.y
    }
}

struct Entry: Comparable, Equatable {
    let key: Point
    let value: String

    static func < (lhs: Entry, rhs: Entry) -> Bool {
        return lhs.key < rhs.key
    }

    static func == (lhs: Entry, rhs: Entry) -> Bool {
        return lhs.key == rhs.key && lhs.value == rhs.value
    }
}

struct BoundingBox {
    let minX: Double
    let minY: Double
    let maxX: Double
    let maxY: Double

    func contains(_ point: Point) -> Bool {
        return point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }
}

struct SSTable {
    let entries: [Entry] // sorted by key

    init(entries: [Entry]) {
        self.entries = entries.sorted()
    }

    // binary search for first index >= key
    func lowerBound(for key: Point) -> Int {
        var low = 0
        var high = entries.count
        while low < high {
            let mid = (low + high) / 2
            if entries[mid].key < key {
                low = mid + 1
            } else {
                high = mid
            }
        }
        return low
    }

    // range query
    func rangeQuery(_ box: BoundingBox) -> [String] {
        var result: [String] = []
        let startKey = Point(x: box.minX, y: box.minY)
        var idx = lowerBound(for: startKey)
        while idx < entries.count {
            let entry = entries[idx]
            if entry.key.x > box.maxX { break }
            if entry.key.y > box.maxY { idx += 1; continue }
            if box.contains(entry.key) {
                result.append(entry.value)
            }
            idx += 1
        }
        return result
    }
}
