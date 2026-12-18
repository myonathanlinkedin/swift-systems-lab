import Foundation

// MARK: - Spatial LSM Tree

public final class SpatialLSMTree {
    // Configuration
    let memTableCapacity: Int
    let maxSegmentsBeforeMerge: Int
    let worldRegion: Rect
    
    // State
    var memTable: MemTable
    var segments: [DiskSegment] = []   // ordered by creation time (newest last)
    var quadRoot: QuadNode
    
    public init(worldRegion: Rect,
                memTableCapacity: Int = 8,
                maxSegmentsBeforeMerge: Int = 4) {
        self.worldRegion = worldRegion
        self.memTableCapacity = memTableCapacity
        self.maxSegmentsBeforeMerge = maxSegmentsBeforeMerge
        self.memTable = MemTable(maxSize: memTableCapacity)
        self.quadRoot = QuadNode(region: worldRegion)
    }
    
    // Public API ------------------------------------------------------------
    
    public func insert(point: Point) {
        // Insert into QuadTree for hierarchical quadrant indexing
        _ = quadRoot.insert(point)
        
        // Insert into mutable buffer
        memTable.add(point)
        if memTable.isFull {
            flush()
        }
    }
    
    public func query(in rect: Rect) -> [Point] {
        var result: [Point] = []
        
        // 1. Query QuadTree (fast hierarchical prune)
        quadRoot.query(in: rect, result: &result)
        
        // 2. Query DiskSegments (sorted runs)
        for seg in segments {
            let segResult = seg.query(in: rect)
            result.append(contentsOf: segResult)
        }
        
        // 3. Deduplicate (same point may appear in both QuadTree and segment)
        // Since Point conforms to Hashable, we can use a Set.
        let unique = Set(result)
        return Array(unique)
    }
    
    // MARK: - Internal mechanics
    
    func flush() {
        // Create a new immutable segment from current memTable
        let newSegment = DiskSegment(points: memTable.points)
        segments.append(newSegment)
        memTable.clear()
        
        // Merge if too many segments
        if segments.count > maxSegmentsBeforeMerge {
            mergeAllSegments()
        }
    }
    
    func mergeAllSegments() {
        // Gather all points from existing segments
        var allPoints: [Point] = []
        for seg in segments {
            allPoints.append(contentsOf: seg.points)
        }
        // Also include any points still in memTable (should be empty after flush)
        allPoints.append(contentsOf: memTable.points)
        
        // Create a single merged segment
        let merged = DiskSegment(points: allPoints)
        segments = [merged]
    }
}
