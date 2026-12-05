import Foundation

// MARK: - Basic Geometry Types

public struct Point: Comparable {
    public var x: Double
    public var y: Double
    public var id: Int
    
    public init(x: Double, y: Double, id: Int) {
        self.x = x
        self.y = y
        self.id = id
    }
    
    // Comparable based on unique identifier (stable ordering)
    public static func < (lhs: Point, rhs: Point) -> Bool {
        return lhs.id < rhs.id
    }
    
    public static func == (lhs: Point, rhs: Point) -> Bool {
        return lhs.id == rhs.id && lhs.x == rhs.x && lhs.y == rhs.y
    }
}

// Axis-aligned rectangle used for queries and node bounds
public struct Rect {
    public var minX: Double
    public var maxX: Double
    public var minY: Double
    public var maxY: Double
    
    public init(minX: Double, maxX: Double, minY: Double, maxY: Double) {
        self.minX = minX
        self.maxX = maxX
        self.minY = minY
        self.maxY = maxY
    }
    
    // Checks whether a point lies inside (including edges)
    public func contains(_ p: Point) -> Bool {
        return p.x >= minX && p.x <= maxX && p.y >= minY && p.y <= maxY
    }
    
    // Checks whether two rectangles intersect (including edges)
    public func intersects(_ other: Rect) -> Bool {
        return !(other.minX > maxX ||
                 other.maxX < minX ||
                 other.minY > maxY ||
                 other.maxY < minY)
    }
}

// Quadrant enumeration for child selection
public enum Quadrant: Int {
    case nw = 0, ne = 1, sw = 2, se = 3
}

// MARK: - Quadtree Node (reference type)

public final class QuadtreeNode {
    public var bounds: Rect
    public var points: [Point] = []
    public var children: [QuadtreeNode?] = [nil, nil, nil, nil] // NW, NE, SW, SE
    
    public init(bounds: Rect) {
        self.bounds = bounds
    }
    
    // Determines which quadrant a point belongs to; assumes point is inside bounds
    public func quadrant(for point: Point) -> Quadrant {
        let midX = (bounds.minX + bounds.maxX) / 2.0
        let midY = (bounds.minY + bounds.maxY) / 2.0
        if point.x <= midX {
            return point.y <= midY ? .sw : .nw
        } else {
            return point.y <= midY ? .se : .ne
        }
    }
    
    // Creates child node for a given quadrant
    public func createChild(for quadrant: Quadrant) {
        let midX = (bounds.minX + bounds.maxX) / 2.0
        let midY = (bounds.minY + bounds.maxY) / 2.0
        let childBounds: Rect
        switch quadrant {
        case .nw:
            childBounds = Rect(minX: bounds.minX, maxX: midX, minY: midY, maxY: bounds.maxY)
        case .ne:
            childBounds = Rect(minX: midX, maxX: bounds.maxX, minY: midY, maxY: bounds.maxY)
        case .sw:
            childBounds = Rect(minX: bounds.minX, maxX: midX, minY: bounds.minY, maxY: midY)
        case .se:
            childBounds = Rect(minX: midX, maxX: bounds.maxX, minY: bounds.minY, maxY: midY)
        }
        children[quadrant.rawValue] = QuadtreeNode(bounds: childBounds)
    }
}

// MARK: - Quadtree (value type wrapper)

public struct Quadtree {
    public var root: QuadtreeNode?
    public var bounds: Rect
    public var nodeCapacity: Int   // max points per node before subdivision
    
    public init(bounds: Rect, nodeCapacity: Int = 4) {
        self.bounds = bounds
        self.nodeCapacity = max(1, nodeCapacity)
        self.root = QuadtreeNode(bounds: bounds)
    }
    
    // Total number of points stored (traverses the tree)
    public func pointCount() -> Int {
        guard let rootNode = root else { return 0 }
        var count = 0
        var stack: [QuadtreeNode] = [rootNode]
        while let node = stack.popLast() {
            count += node.points.count
            for child in node.children {
                if let c = child {
                    stack.append(c)
                }
            }
        }
        return count
    }
    
    // MARK: Insertion
    
    public mutating func insert(_ point: Point) {
        guard var rootNode = root else {
            // Should never happen because init creates a root
            root = QuadtreeNode(bounds: bounds)
            insert(point)
            return
        }
        insert(point, into: rootNode)
    }
    
    private mutating func insert(_ point: Point, into node: QuadtreeNode) {
        // If point lies outside the overall bounds, ignore (could also assert)
        guard bounds.contains(point) else { return }
        
        // If node is leaf and has capacity, store point here
        if node.children.allSatisfy({ $0 == nil }) && node.points.count < nodeCapacity {
            node.points.append(point)
            return
        }
        
        // Subdivide if necessary
        if node.children.allSatisfy({ $0 == nil }) {
            // Split existing points among children
            for existing in node.points {
                let quad = node.quadrant(for: existing)
                if node.children[quad.rawValue] == nil {
                    node.createChild(for: quad)
                }
                if let child = node.children[quad.rawValue] {
                    insert(existing, into: child)
                }
            }
            node.points.removeAll(keepingCapacity: true)
        }
        
        // Insert new point into appropriate child
        let quad = node.quadrant(for: point)
        if node.children[quad.rawValue] == nil {
            node.createChild(for: quad)
        }
        if let child = node.children[quad.rawValue] {
            insert(point, into: child)
        }
    }
    
    // MARK: Range Query
    
    public func query(in rect: Rect) -> [Point] {
        guard let rootNode = root else { return [] }
        var result: [Point] = []
        var stack: [QuadtreeNode] = [rootNode]
        while let node = stack.popLast() {
            // Skip subtrees that do not intersect query rectangle
            if !node.bounds.intersects(rect) {
                continue
            }
            // Add points that lie inside query rectangle
            for p in node.points where rect.contains(p) {
                result.append(p)
            }
            // Push children for further inspection
            for child in node.children {
                if let c = child {
                    stack.append(c)
                }
            }
        }
        return result
    }
    
    // MARK: Bulk Extraction (used for merging)
    
    public func allPoints() -> [Point] {
        guard let rootNode = root else { return [] }
        var result: [Point] = []
        var stack: [QuadtreeNode] = [rootNode]
        while let node = stack.popLast() {
            result.append(contentsOf: node.points)
            for child in node.children {
                if let c = child {
                    stack.append(c)
                }
            }
        }
        return result
    }
    
    // MARK: Merging two quadtrees (static)
    
    public static func merge(_ a: Quadtree, _ b: Quadtree) -> Quadtree {
        // Both trees must share identical bounds and node capacity for deterministic behavior
        precondition(a.bounds.minX == b.bounds.minX &&
                     a.bounds.maxX == b.bounds.maxX &&
                     a.bounds.minY == b.bounds.minY &&
                     a.bounds.maxY == b.bounds.maxY,
                     "Cannot merge quadtrees with different bounds")
        precondition(a.nodeCapacity == b.nodeCapacity,
                     "Cannot merge quadtrees with different node capacities")
        var merged = Quadtree(bounds: a.bounds, nodeCapacity: a.nodeCapacity)
        let pointsA = a.allPoints()
        let pointsB = b.allPoints()
        for p in pointsA {
            merged.insert(p)
        }
        for p in pointsB {
            merged.insert(p)
        }
        return merged
    }
}

// MARK: - LSM Tree for Points (using Quadtrees as components)

public final class LSMTree {
    public var bounds: Rect
    public var nodeCapacity: Int
    public var memTable: Quadtree          // mutable in‑memory component
    public var levels: [Quadtree?] = []    // immutable on‑disk components (simulated)
    public var flushThreshold: Int         // number of points that trigger a flush
    
    public init(bounds: Rect, nodeCapacity: Int = 4, flushThreshold: Int = 64) {
        self.bounds = bounds
        self.nodeCapacity = max(1, nodeCapacity)
        self.flushThreshold = max(1, flushThreshold)
        self.memTable = Quadtree(bounds: bounds, nodeCapacity: nodeCapacity)
    }
    
    // Insert a point into the mutable memTable; flush if needed
    public func insert(_ point: Point) {
        memTable.insert(point)
        if memTable.pointCount() >= flushThreshold {
            flush()
        }
    }
    
    // Flush memTable into the hierarchical levels using LSM merge policy
    func flush() {
        var carry = memTable
        memTable = Quadtree(bounds: bounds, nodeCapacity: nodeCapacity)
        var level = 0
        while true {
            if level >= levels.count {
                // Extend levels array
                levels.append(carry)
                break
            }
            if let existing = levels[level] {
                // Merge and propagate to next level
                carry = Quadtree.merge(existing, carry)
                levels[level] = nil
                level += 1
            } else {
                // Place merged tree into empty slot
                levels[level] = carry
                break
            }
        }
    }
    
    // Range query across all levels (including current memTable)
    public func query(in rect: Rect) -> [Point] {
        var result: [Point] = memTable.query(in: rect)
        for optTree in levels {
            if let tree = optTree {
                result.append(contentsOf: tree.query(in: rect))
            }
        }
        // Remove possible duplicates (same id) – LSM may contain overlapping points after merges
        var unique: [Int: Point] = [:]
        for p in result {
            unique[p.id] = p
        }
        return Array(unique.values)
    }
    
    // Helper to retrieve total number of stored points (all levels + memTable)
    public func totalPointCount() -> Int {
        var count = memTable.pointCount()
        for optTree in levels {
            if let tree = optTree {
                count += tree.pointCount()
            }
        }
        return count
    }
}
