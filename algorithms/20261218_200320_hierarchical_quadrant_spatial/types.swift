import Foundation

// MARK: - Basic Geometry Types

public struct Point: Comparable, Hashable {
    public let x: Double
    public let y: Double
    public let id: String   // blockchain transaction identifier
    
    public init(x: Double, y: Double, id: String) {
        self.x = x
        self.y = y
        self.id = id
    }
    
    // Comparable: lexicographic order (x, then y)
    public static func < (lhs: Point, rhs: Point) -> Bool {
        if lhs.x != rhs.x {
            return lhs.x < rhs.x
        }
        return lhs.y < rhs.y
    }
    
    public static func == (lhs: Point, rhs: Point) -> Bool {
        return lhs.x == rhs.x && lhs.y == rhs.y && lhs.id == rhs.id
    }
}

// Axis-aligned bounding rectangle
public struct Rect {
    public let minX: Double
    public let minY: Double
    public let maxX: Double
    public let maxY: Double
    
    public init(minX: Double, minY: Double, maxX: Double, maxY: Double) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
    }
    
    public func contains(_ point: Point) -> Bool {
        return point.x >= minX && point.x <= maxX &&
               point.y >= minY && point.y <= maxY
    }
    
    public func intersects(_ other: Rect) -> Bool {
        return !(other.maxX < minX || other.minX > maxX ||
                 other.maxY < minY || other.minY > maxY)
    }
}

// MARK: - QuadTree Node (in‑memory hierarchical quadrant)

public final class QuadNode {
    public let region: Rect
    let capacity: Int
    var points: [Point] = []
    var children: [QuadNode]? = nil   // order: NW, NE, SW, SE
    
    public init(region: Rect, capacity: Int = 4) {
        self.region = region
        self.capacity = capacity
    }
    
    // Insert point; returns false if point lies outside region
    @discardableResult
    public func insert(_ point: Point) -> Bool {
        guard region.contains(point) else { return false }
        
        if points.count < capacity && children == nil {
            points.append(point)
            return true
        }
        
        if children == nil {
            subdivide()
        }
        
        // Forward to appropriate child
        for child in children! {
            if child.insert(point) {
                return true
            }
        }
        // Should never reach here
        return false
    }
    
    // Retrieve all points inside a query rectangle
    public func query(in rect: Rect, result: inout [Point]) {
        guard region.intersects(rect) else { return }
        
        for p in points where rect.contains(p) {
            result.append(p)
        }
        
        guard let children = children else { return }
        for child in children {
            child.query(in: rect, result: &result)
        }
    }
    
    // MARK: - Private helpers
    
    func subdivide() {
        let midX = (region.minX + region.maxX) / 2.0
        let midY = (region.minY + region.maxY) / 2.0
        
        let nw = Rect(minX: region.minX, minY: midY, maxX: midX, maxY: region.maxY)
        let ne = Rect(minX: midX, minY: midY, maxX: region.maxX, maxY: region.maxY)
        let sw = Rect(minX: region.minX, minY: region.minY, maxX: midX, maxY: midY)
        let se = Rect(minX: midX, minY: region.minY, maxX: region.maxX, maxY: midY)
        
        children = [
            QuadNode(region: nw, capacity: capacity),
            QuadNode(region: ne, capacity: capacity),
            QuadNode(region: sw, capacity: capacity),
            QuadNode(region: se, capacity: capacity)
        ]
    }
}

// MARK: - MemTable (mutable in‑memory buffer)

public struct MemTable {
    public var points: [Point] = []
    public let maxSize: Int
    
    public init(maxSize: Int = 8) {
        self.maxSize = maxSize
    }
    
    public mutating func add(_ point: Point) {
        points.append(point)
    }
    
    public var isFull: Bool {
        return points.count >= maxSize
    }
    
    public mutating func clear() {
        points.removeAll(keepingCapacity: true)
    }
}

// MARK: - DiskSegment (immutable sorted run)

public struct DiskSegment {
    public let points: [Point]   // sorted by (x, y)
    
    public init(points unsorted: [Point]) {
        // Store points sorted for efficient range queries
        self.points = unsorted.sorted()
    }
    
    // Binary search lower bound for x coordinate
    func lowerBoundX(_ x: Double) -> Int {
        var lo = 0
        var hi = points.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if points[mid].x < x {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        return lo
    }
    
    // Retrieve points inside rectangle
    public func query(in rect: Rect) -> [Point] {
        var result: [Point] = []
        let start = lowerBoundX(rect.minX)
        var idx = start
        while idx < points.count && points[idx].x <= rect.maxX {
            let p = points[idx]
            if p.y >= rect.minY && p.y <= rect.maxY {
                result.append(p)
            }
            idx += 1
        }
        return result
    }
}
